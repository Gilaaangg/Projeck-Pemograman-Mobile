const functions = require('firebase-functions');
const admin = require('firebase-admin');
const axios = require('axios');

admin.initializeApp();
const db = admin.firestore();

// ─── Konfigurasi Midtrans Sandbox ───
// Server Key disimpan di environment Firebase Functions atau default Sandbox
const MIDTRANS_SERVER_KEY = functions.config().midtrans?.server_key || 'SB-Mid-server-uXs7c2yapea-QL0Dkz3E4D.3';
const MIDTRANS_API_URL = 'https://app.sandbox.midtrans.com/snap/v1/transactions';

/**
 * Cloud Function: createMidtransTransaction
 * Dipanggil dari Flutter app setelah order dibuat di Firestore
 * Membuat Snap transaction dan mengembalikan snapUrl + snapToken
 */
exports.createMidtransTransaction = functions.https.onCall(async (data, context) => {
  // Verifikasi user sudah login
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User harus login.');
  }

  const { orderId, paymentType } = data;
  if (!orderId || !paymentType) {
    throw new functions.https.HttpsError('invalid-argument', 'orderId dan paymentType wajib diisi.');
  }

  try {
    // Ambil data order dari Firestore
    const orderDoc = await db.collection('orders').doc(orderId).get();
    if (!orderDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Pesanan tidak ditemukan.');
    }
    const order = orderDoc.data();

    // Ambil data user
    const userDoc = await db.collection('users').doc(context.auth.uid).get();
    const user = userDoc.exists ? userDoc.data() : {};

    // Hitung amount sesuai tipe pembayaran
    const isDP = paymentType === 'DP';
    const grossAmount = isDP ? (order.jumlah_dp || Math.ceil(order.total_harga * order.dp_persen / 100)) : (order.sisa_pembayaran || order.total_harga);
    const midtransOrderId = isDP ? `${order.nomor_pesanan}-DP` : `${order.nomor_pesanan}-LUNAS`;

    // Buat item details dari order items subcollection
    const itemsSnap = await db.collection('orders').doc(orderId).collection('order_items').get();
    const itemDetails = itemsSnap.docs.map(doc => {
      const item = doc.data();
      return {
        id: doc.id,
        price: item.harga_satuan,
        quantity: item.jumlah,
        name: item.nama_produk.substring(0, 50),
      };
    });

    // Payload ke Midtrans Snap API
    const snapPayload = {
      transaction_details: {
        order_id: midtransOrderId,
        gross_amount: grossAmount,
      },
      customer_details: {
        first_name: user.nama || user.email?.split('@')[0] || 'Pelanggan',
        email: user.email || context.auth.token.email || '',
        phone: user.telepon || '',
      },
      item_details: itemDetails.length > 0 ? itemDetails : [{
        id: orderId,
        price: grossAmount,
        quantity: 1,
        name: isDP ? `DP Pesanan ${order.nomor_pesanan}` : `Pelunasan ${order.nomor_pesanan}`,
      }],
      callbacks: {
        finish: `dapurluna://payment/finish`,
        error: `dapurluna://payment/error`,
        pending: `dapurluna://payment/pending`,
      },
    };

    // Panggil Midtrans Snap API
    const authHeader = Buffer.from(`${MIDTRANS_SERVER_KEY}:`).toString('base64');
    const response = await axios.post(MIDTRANS_API_URL, snapPayload, {
      headers: {
        'Authorization': `Basic ${authHeader}`,
        'Content-Type': 'application/json',
      },
    });

    const { token, redirect_url } = response.data;

    // Simpan snap_url & midtrans_order_id ke Firestore
    const updateData = {
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    };
    if (isDP) {
      updateData.snap_url_dp = redirect_url;
      updateData.midtrans_order_id_dp = midtransOrderId;
    } else {
      updateData.snap_url_lunas = redirect_url;
      updateData.midtrans_order_id_lunas = midtransOrderId;
    }
    await db.collection('orders').doc(orderId).update(updateData);

    return {
      snapToken: token,
      snapUrl: redirect_url,
      midtransOrderId: midtransOrderId,
    };
  } catch (error) {
    console.error('Error creating Midtrans transaction:', error.response?.data || error.message);
    throw new functions.https.HttpsError('internal', `Gagal membuat transaksi: ${error.message}`);
  }
});

/**
 * Cloud Function: midtransWebhook (HTTP)
 * Menerima notifikasi pembayaran dari Midtrans
 * URL: https://us-central1-PROJECT_ID.cloudfunctions.net/midtransWebhook
 */
exports.midtransWebhook = functions.https.onRequest(async (req, res) => {
  if (req.method !== 'POST') {
    res.status(405).send('Method Not Allowed');
    return;
  }

  const notification = req.body;
  const { order_id, transaction_status, fraud_status, gross_amount } = notification;

  console.log('Midtrans webhook received:', JSON.stringify(notification));

  try {
    // Verifikasi signature key (opsional tapi disarankan untuk production)
    // const crypto = require('crypto');
    // const signatureKey = crypto.createHash('sha512')
    //   .update(`${order_id}${notification.status_code}${gross_amount}${MIDTRANS_SERVER_KEY}`)
    //   .digest('hex');
    // if (signatureKey !== notification.signature_key) { res.status(401).send('Invalid signature'); return; }

    // Parse order ID: DL-XXXX-DP atau DL-XXXX-LUNAS
    const isDP = order_id.endsWith('-DP');
    const isLunas = order_id.endsWith('-LUNAS');
    const nomorPesanan = isDP ? order_id.replace('-DP', '') : order_id.replace('-LUNAS', '');

    // Cari order berdasarkan nomor_pesanan
    const ordersSnap = await db.collection('orders')
      .where('nomor_pesanan', '==', nomorPesanan)
      .limit(1)
      .get();

    if (ordersSnap.empty) {
      console.error('Order not found:', nomorPesanan);
      res.status(404).send('Order not found');
      return;
    }

    const orderDoc = ordersSnap.docs[0];
    const orderId = orderDoc.id;
    const order = orderDoc.data();

    // Mapping status Midtrans ke status aplikasi
    let newPaymentStatus = null;
    let newOrderStatus = null;
    const now = admin.firestore.FieldValue.serverTimestamp();

    if (transaction_status === 'capture' || transaction_status === 'settlement') {
      if (fraud_status === 'accept' || !fraud_status) {
        if (isDP) {
          newPaymentStatus = 'dp_dibayar';
          newOrderStatus = 'diproses';
        } else if (isLunas) {
          newPaymentStatus = 'lunas';
          newOrderStatus = order.status_pesanan === 'siap_diambil' ? 'siap_diambil' : 'diproses';
        }
      }
    } else if (transaction_status === 'pending') {
      newPaymentStatus = 'menunggu_konfirmasi';
    } else if (transaction_status === 'deny' || transaction_status === 'cancel' || transaction_status === 'expire') {
      newPaymentStatus = 'gagal';
    }

    if (newPaymentStatus) {
      const updateData = {
        status_pembayaran: newPaymentStatus,
        updated_at: now,
      };
      if (newOrderStatus) updateData.status_pesanan = newOrderStatus;
      if (isDP && (transaction_status === 'capture' || transaction_status === 'settlement')) {
        updateData.dp_paid_at = now;
      } else if (isLunas && (transaction_status === 'capture' || transaction_status === 'settlement')) {
        updateData.paid_at = now;
      }
      await db.collection('orders').doc(orderId).update(updateData);
      console.log(`Order ${orderId} updated: payment=${newPaymentStatus}, order=${newOrderStatus}`);
    }

    res.status(200).send('OK');
  } catch (error) {
    console.error('Webhook error:', error);
    res.status(500).send('Internal Server Error');
  }
});
