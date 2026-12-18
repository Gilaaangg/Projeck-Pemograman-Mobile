/**
 * Cloud Functions — Dapur Luna
 *
 * Fungsi-fungsi yang dijalankan di server (bukan di client):
 *
 * 1. midtransWebhook     — Menerima notifikasi pembayaran dari Midtrans
 *                           Verifikasi signature_key & gross_amount
 *                           Idempotent (aman dipanggil berkali-kali)
 *
 * 2. createMidtransTransaction — Membuat transaksi Midtrans dari server
 *                                 Server Key HANYA ada di sini (env vars)
 *
 * 3. autoCancelOrders    — Scheduled function, jalan tiap jam
 *                           Cancel pesanan yang belum bayar > 24 jam
 *
 * KEAMANAN:
 * - Server Key Midtrans disimpan di environment variables
 * - Signature key diverifikasi di setiap webhook
 * - Semua operasi Firestore menggunakan Admin SDK
 */

const { onRequest } = require("firebase-functions/v2/https");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");
const crypto = require("crypto");

// Inisialisasi Firebase Admin SDK
admin.initializeApp();
const db = admin.firestore();

// ═══════════════════════════════════════════════════════════
// 1. MIDTRANS WEBHOOK
// ═══════════════════════════════════════════════════════════

/**
 * Endpoint untuk menerima notifikasi pembayaran dari Midtrans
 *
 * Midtrans akan POST ke URL ini setiap ada perubahan status pembayaran.
 *
 * Verifikasi:
 * - signature_key = SHA512(order_id + status_code + gross_amount + server_key)
 * - gross_amount harus cocok dengan data di Firestore
 *
 * Idempotent: aman jika dipanggil berkali-kali dengan data yang sama
 */
exports.midtransWebhook = onRequest(
  { cors: false, region: "asia-southeast2" },
  async (req, res) => {
    // Hanya terima POST
    if (req.method !== "POST") {
      res.status(405).send("Method Not Allowed");
      return;
    }

    try {
      const notification = req.body;
      const {
        order_id,
        status_code,
        gross_amount,
        signature_key,
        transaction_status,
        fraud_status,
      } = notification;

      // ─── Verifikasi Signature Key ───
      const serverKey = process.env.MIDTRANS_SERVER_KEY;
      if (!serverKey) {
        console.error("MIDTRANS_SERVER_KEY not set in environment");
        res.status(500).send("Server configuration error");
        return;
      }

      const expectedSignature = crypto
        .createHash("sha512")
        .update(order_id + status_code + gross_amount + serverKey)
        .digest("hex");

      if (signature_key !== expectedSignature) {
        console.error("Invalid signature key for order:", order_id);
        res.status(403).send("Invalid signature");
        return;
      }

      // ─── Parse Order ID ───
      // Format: DL-XXXX-DP atau DL-XXXX-LUNAS
      const parts = order_id.split("-");
      const nomorPesanan = `${parts[0]}-${parts[1]}`; // DL-XXXX
      const paymentType = parts[2]; // DP atau LUNAS

      // ─── Cari pesanan di Firestore ───
      const ordersSnapshot = await db
        .collection("orders")
        .where("nomor_pesanan", "==", nomorPesanan)
        .limit(1)
        .get();

      if (ordersSnapshot.empty) {
        console.error("Order not found:", nomorPesanan);
        res.status(404).send("Order not found");
        return;
      }

      const orderDoc = ordersSnapshot.docs[0];
      const orderData = orderDoc.data();

      // ─── Verifikasi Gross Amount ───
      let expectedAmount;
      if (paymentType === "DP") {
        expectedAmount = orderData.jumlah_dp;
      } else if (paymentType === "LUNAS") {
        // Jika Pre-Order dan sudah bayar DP → ini pembayaran sisa
        if (orderData.jenis_pesanan === "pre_order" &&
            orderData.status_pembayaran === "dp_dibayar") {
          expectedAmount = orderData.sisa_pembayaran;
        } else {
          expectedAmount = orderData.total_harga;
        }
      }

      if (expectedAmount && parseInt(gross_amount) !== expectedAmount) {
        console.error(
          `Amount mismatch for ${order_id}: expected ${expectedAmount}, got ${gross_amount}`
        );
        res.status(400).send("Amount mismatch");
        return;
      }

      // ─── Update Status Berdasarkan Transaction Status ───
      const now = admin.firestore.FieldValue.serverTimestamp();
      let updateData = { updated_at: now };

      if (
        transaction_status === "capture" ||
        transaction_status === "settlement"
      ) {
        // Pembayaran berhasil
        if (fraud_status && fraud_status !== "accept") {
          // Fraud detected
          updateData.status_pembayaran = "gagal";
        } else if (paymentType === "DP") {
          // DP berhasil dibayar
          updateData.status_pembayaran = "dp_dibayar";
          updateData.status_pesanan = "diproses";
          updateData.dp_paid_at = now;
        } else {
          // Lunas (baik langsung maupun pelunasan PO)
          updateData.status_pembayaran = "lunas";
          updateData.paid_at = now;
          if (orderData.status_pesanan === "menunggu_pembayaran") {
            updateData.status_pesanan = "diproses";
          }
        }
      } else if (
        transaction_status === "cancel" ||
        transaction_status === "deny"
      ) {
        updateData.status_pembayaran = "gagal";
        updateData.cancelled_at = now;
      } else if (transaction_status === "expire") {
        updateData.status_pembayaran = "kadaluarsa";
        updateData.expired_at = now;
        updateData.status_pesanan = "dibatalkan";
      } else if (transaction_status === "pending") {
        // Masih menunggu — tidak perlu update apa-apa
        res.status(200).send("OK — pending");
        return;
      }

      // ─── Update Firestore (idempotent) ───
      await orderDoc.ref.update(updateData);

      console.log(
        `Order ${order_id} updated: ${transaction_status} → ${JSON.stringify(updateData)}`
      );
      res.status(200).send("OK");
    } catch (error) {
      console.error("Webhook error:", error);
      res.status(500).send("Internal Server Error");
    }
  }
);

// ═══════════════════════════════════════════════════════════
// 2. CREATE MIDTRANS TRANSACTION (Callable Function)
// ═══════════════════════════════════════════════════════════

/**
 * Membuat transaksi Midtrans dari server
 *
 * Dipanggil dari client melalui Firebase Callable Function.
 * Server Key HANYA ada di sini — TIDAK BOLEH ada di client.
 *
 * @param {string} orderId - ID pesanan di Firestore
 * @param {string} paymentType - "DP" atau "LUNAS"
 * @returns {string} snapUrl - URL halaman pembayaran Midtrans Snap
 */
exports.createMidtransTransaction = onCall(
  { region: "asia-southeast2" },
  async (request) => {
    // Pastikan user sudah login
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Kamu harus login terlebih dahulu");
    }

    const { orderId, paymentType } = request.data;

    if (!orderId || !paymentType) {
      throw new HttpsError("invalid-argument", "orderId dan paymentType wajib diisi");
    }

    try {
      // Ambil data pesanan
      const orderDoc = await db.collection("orders").doc(orderId).get();
      if (!orderDoc.exists) {
        throw new HttpsError("not-found", "Pesanan tidak ditemukan");
      }

      const orderData = orderDoc.data();

      // Pastikan user adalah pemilik pesanan
      if (orderData.user_id !== request.auth.uid) {
        throw new HttpsError("permission-denied", "Kamu tidak punya akses ke pesanan ini");
      }

      // Tentukan amount dan order ID Midtrans
      let amount;
      let midtransOrderId;

      if (paymentType === "DP") {
        amount = orderData.jumlah_dp;
        midtransOrderId = `${orderData.nomor_pesanan}-DP`;
      } else {
        if (orderData.jenis_pesanan === "pre_order" &&
            orderData.status_pembayaran === "dp_dibayar") {
          amount = orderData.sisa_pembayaran;
        } else {
          amount = orderData.total_harga;
        }
        midtransOrderId = `${orderData.nomor_pesanan}-LUNAS`;
      }

      // Ambil data user untuk customer details
      const userDoc = await db.collection("users").doc(request.auth.uid).get();
      const userData = userDoc.data();

      // ─── Buat transaksi Midtrans ───
      const serverKey = process.env.MIDTRANS_SERVER_KEY;
      const authString = Buffer.from(serverKey + ":").toString("base64");

      const response = await fetch(
        "https://app.sandbox.midtrans.com/snap/v1/transactions",
        {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "Accept": "application/json",
            Authorization: `Basic ${authString}`,
          },
          body: JSON.stringify({
            transaction_details: {
              order_id: midtransOrderId,
              gross_amount: amount,
            },
            customer_details: {
              first_name: userData?.nama_lengkap || "Pelanggan",
              email: userData?.email || request.auth.token.email,
              phone: userData?.no_telepon || "",
            },
            enabled_payments: ["gopay", "bca_va", "other_qris"],
          }),
        }
      );

      const result = await response.json();

      if (!response.ok) {
        console.error("Midtrans API error:", result);
        throw new HttpsError("internal", "Gagal membuat transaksi pembayaran");
      }

      // ─── Simpan Snap URL ke Firestore ───
      const updateData = {
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      };

      if (paymentType === "DP") {
        updateData.midtrans_order_id_dp = midtransOrderId;
        updateData.snap_url_dp = result.redirect_url;
      } else {
        updateData.midtrans_order_id_lunas = midtransOrderId;
        updateData.snap_url_lunas = result.redirect_url;
      }

      await orderDoc.ref.update(updateData);

      return {
        snapUrl: result.redirect_url,
        snapToken: result.token,
        midtransOrderId: midtransOrderId,
      };
    } catch (error) {
      if (error instanceof HttpsError) throw error;
      console.error("Create transaction error:", error);
      throw new HttpsError("internal", "Terjadi kesalahan saat membuat transaksi");
    }
  }
);

// ═══════════════════════════════════════════════════════════
// 3. AUTO-CANCEL ORDERS (Scheduled — setiap jam)
// ═══════════════════════════════════════════════════════════

/**
 * Otomatis batalkan pesanan yang belum dibayar setelah 24 jam
 *
 * Berjalan setiap jam sebagai scheduled function.
 * Mengecek pesanan dengan status_pembayaran = "belum_bayar"
 * yang created_at > 24 jam yang lalu.
 */
exports.autoCancelOrders = onSchedule(
  {
    schedule: "every 1 hours",
    region: "asia-southeast2",
    timeZone: "Asia/Jakarta",
  },
  async () => {
    const cutoffTime = new Date();
    cutoffTime.setHours(cutoffTime.getHours() - 24);

    const cutoffTimestamp = admin.firestore.Timestamp.fromDate(cutoffTime);

    try {
      const expiredOrders = await db
        .collection("orders")
        .where("status_pembayaran", "==", "belum_bayar")
        .where("created_at", "<", cutoffTimestamp)
        .get();

      if (expiredOrders.empty) {
        console.log("No expired orders found");
        return;
      }

      const batch = db.batch();
      const now = admin.firestore.FieldValue.serverTimestamp();

      for (const doc of expiredOrders.docs) {
        batch.update(doc.ref, {
          status_pesanan: "dibatalkan",
          status_pembayaran: "kadaluarsa",
          cancelled_at: now,
          expired_at: now,
          updated_at: now,
        });

        // Kembalikan stok produk yang belum dibayar
        const itemsSnapshot = await doc.ref.collection("order_items").get();
        itemsSnapshot.forEach((itemDoc) => {
          const item = itemDoc.data();
          if (item.product_id && item.jumlah) {
            const productRef = db.collection("products").doc(item.product_id);
            batch.update(productRef, {
              stok: admin.firestore.FieldValue.increment(item.jumlah),
              updated_at: now,
            });
          }
        });
      }

      await batch.commit();
      console.log(`Auto-cancelled ${expiredOrders.size} orders and restored stock.`);
    } catch (error) {
      console.error("Auto-cancel error:", error);
    }
  }
);

