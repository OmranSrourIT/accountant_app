package com.example.accountant_app
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothSocket
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Bundle
import android.util.Log
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedOutputStream
import java.io.ByteArrayOutputStream
import java.util.UUID
class MainActivity : FlutterFragmentActivity() {

companion object {
    private const val PRINT_CHANNEL = "printer_channel"
    private const val PAYMENT_CHANNEL = "minesec/payment"
    private const val TAG = "BluetoothPrinter"
    private const val PRINTER_WIDTH = 576
    private const val CHUNK_HEIGHT = 256
}

private var cachedSocket: BluetoothSocket? = null
private var cachedMac: String? = null

private lateinit var paymentChannel: MethodChannel
private lateinit var tpayManager: TPayManager

override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)

    MethodChannel(
        flutterEngine.dartExecutor.binaryMessenger,
        PRINT_CHANNEL
    ).setMethodCallHandler { call, result ->

        when (call.method) {
            "getPairedPrinters" -> {
                try {
                    val adapter = BluetoothAdapter.getDefaultAdapter()

                    if (adapter == null) {
                        result.error(
                            "BLUETOOTH_NOT_SUPPORTED",
                            "الجهاز لا يدعم Bluetooth",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    val printers = adapter.bondedDevices.map { device ->
                        mapOf(
                            "name" to (device.name ?: "Unknown printer"),
                            "mac" to device.address
                        )
                    }

                    result.success(printers)
                } catch (e: SecurityException) {
                    result.error(
                        "BLUETOOTH_PERMISSION_DENIED",
                        "لم يتم السماح بالوصول إلى Bluetooth",
                        null
                    )
                } catch (e: Exception) {
                    result.error(
                        "GET_PRINTERS_FAILED",
                        e.message,
                        null
                    )
                }
            }

            "printImage" -> {
                val mac = call.argument<String>("mac")
                val image = call.argument<ByteArray>("image")

                if (mac.isNullOrBlank() || image == null || image.isEmpty()) {
                    result.error(
                        "INVALID_PRINT_DATA",
                        "بيانات الطباعة غير مكتملة",
                        null
                    )
                    return@setMethodCallHandler
                }

                try {
                    val bitmap = BitmapFactory.decodeByteArray(
                        image,
                        0,
                        image.size
                    )

                    if (bitmap == null) {
                        result.error(
                            "INVALID_IMAGE",
                            "تعذر قراءة صورة الطباعة",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    val printerBytes = bitmapToEscPosBytes(bitmap)

                    Thread {
                        try {
                            sendToPrinter(mac, printerBytes)
                            Log.d(TAG, "Printing completed")
                        } catch (e: Exception) {
                            Log.e(TAG, "Printing failed", e)
                        }
                    }.start()

                    result.success(true)
                } catch (e: Exception) {
                    result.error(
                        "PRINT_FAILED",
                        e.message,
                        null
                    )
                }
            }

            "closePrinterConnection" -> {
                closePrinterConnection()
                result.success(true)
            }

            else -> result.notImplemented()
        }
    }

    // =============================
    // PAYMENT: MineSec / Tabadul
    // =============================
    paymentChannel = MethodChannel(
        flutterEngine.dartExecutor.binaryMessenger,
        PAYMENT_CHANNEL
    )

    tpayManager = TPayManager(this)

    tpayManager.onResult = { success, data, error ->
        runOnUiThread {
            if (success && data != null) {
                paymentChannel.invokeMethod(
                    "paymentResult",
                    mapOf(
                        "rspCode" to "00",
                        "rspMsg" to "APPROVED",
                        "tranId" to data.tranId,
                        "trace" to data.trace,
                        "tranStatus" to data.tranStatus,
                        "posMessageId" to data.posMessageId,
                        "totalAmount" to data.totalAmount.toString(),
                        "approvalCode" to data.approvalCode,
                        "rrn" to data.rrn,
                        "paymentMethod" to data.paymentMethod,
                        "maskedAccount" to data.maskedAccount,
                        "cvmPerformed" to data.cvmPerformed,
                        "acqMid" to data.acqMid,
                        "acqTid" to data.acqTid,
                        "mchAddress" to data.mchAddress,
                        "mchName" to data.mchName,
                        "createByName" to data.createByName,
                        "createdAt" to data.createdAt,
                        "updatedAt" to data.updatedAt,
                        "tranType" to data.tranType,
                        "entryMode" to data.entryMode
                    )
                )
            } else {
                paymentChannel.invokeMethod(
                    "paymentResult",
                    mapOf(
                        "rspCode" to "-1",
                        "rspMsg" to (error ?: "FAILED")
                    )
                )
            }
        }
    }


    tpayManager.onEnquiryResult = { success, data, rspCode, rspMsg ->
    runOnUiThread {
        if (success && data != null) {
            paymentChannel.invokeMethod(
                "paymentEnquiryResult",
                mapOf(
                    "rspCode" to "00",
                    "rspMsg" to (rspMsg ?: "ENQUIRY_SUCCESS"),
                    "tranId" to data.tranId,
                    "trace" to data.trace,
                    "rrn" to data.rrn,
                    "tranType" to data.tranType,
                    "tranStatus" to data.tranStatus,
                    "approvalCode" to data.approvalCode,
                    "paymentMethod" to data.paymentMethod,
                    "entryMode" to data.entryMode,
                    "maskedAccount" to data.maskedAccount,
                    "cvmPerformed" to data.cvmPerformed,
                    "acqMid" to data.acqMid,
                    "acqTid" to data.acqTid,
                    "posMessageId" to data.posMessageId,
                    "mchAddress" to data.mchAddress,
                    "mchName" to data.mchName,
                    "totalAmount" to data.totalAmount.toString(),
                    "createByName" to data.createByName,
                    "createdAt" to data.createdAt,
                    "updatedAt" to data.updatedAt
                )
            )
        } else {
            paymentChannel.invokeMethod(
                "paymentEnquiryResult",
                mapOf(
                    "rspCode" to (rspCode ?: "-1"),
                    "rspMsg" to (rspMsg ?: "تعذر الاستعلام عن العملية")
                )
            )
        }
    }
}

     

    paymentChannel.setMethodCallHandler { call, result ->
        when (call.method) {
            "startPayment" -> {
                val amount = call.argument<Double>("amount") ?: 0.0
                val referenceId = call.argument<String>("referenceId")?.trim().orEmpty()

                if (amount <= 0.0) {
                    result.error(
                        "INVALID_AMOUNT",
                        "Payment amount must be greater than zero",
                        null
                    )
                    return@setMethodCallHandler
                }

                if (referenceId.isEmpty()) {
                    result.error(
                        "INVALID_REFERENCE",
                        "Payment reference is required",
                        null
                    )
                    return@setMethodCallHandler
                }

                try {
                    tpayManager.startPayment(amount, referenceId)
                    result.success(mapOf("status" to "PAYMENT_STARTED"))
                } catch (e: Exception) {
                    result.error("PAYMENT_START_FAILED", e.message, null)
                }
            }

            "enquirePaymentByReference" -> {
    val referenceId =
        call.argument<String>("referenceId")?.trim().orEmpty()

    if (referenceId.isEmpty()) {
        result.error(
            "INVALID_REFERENCE",
            "مرجع الدفع غير موجود",
            null
        )
        return@setMethodCallHandler
    }

    try {
        tpayManager.enquirePaymentByMessageId(referenceId)
        result.success(mapOf("status" to "ENQUIRY_STARTED"))
    } catch (e: Exception) {
        result.error(
            "ENQUIRY_START_FAILED",
            e.message ?: "تعذر بدء الاستعلام",
            null
        )
    }
}

            else -> result.notImplemented()
        }
    }
}

override fun onDestroy() {
    closePrinterConnection()
    super.onDestroy()
}

private fun getPrinterOutputStream(mac: String): BufferedOutputStream {
    if (cachedSocket?.isConnected == true && cachedMac == mac) {
        return BufferedOutputStream(
            cachedSocket!!.outputStream,
            8192
        )
    }

    try {
        cachedSocket?.close()
    } catch (_: Exception) {
    }

    val adapter = BluetoothAdapter.getDefaultAdapter()
        ?: throw Exception("Bluetooth غير متوفر")

    val device = adapter.getRemoteDevice(mac)

    val uuid = UUID.fromString(
        "00001101-0000-1000-8000-00805F9B34FB"
    )

    val socket = device.createRfcommSocketToServiceRecord(uuid)

    socket.connect()

    cachedSocket = socket
    cachedMac = mac

    return BufferedOutputStream(
        socket.outputStream,
        8192
    )
}

private fun sendToPrinter(
    mac: String,
    data: ByteArray
) {
    val output = getPrinterOutputStream(mac)

    output.write(data)

    // تغذية الورق بعد الطباعة
    output.write(
        byteArrayOf(
            0x0A,
            0x0A,
            0x0A,
            0x0A,
            0x0A
        )
    )

    output.flush()
}

private fun closePrinterConnection() {
    try {
        cachedSocket?.close()
    } catch (_: Exception) {
    }

    cachedSocket = null
    cachedMac = null
}

 private fun bitmapToEscPosBytes(
    bitmap: Bitmap
): ByteArray {
    val targetWidth = 576

    val scaled = if (bitmap.width == targetWidth) {
        bitmap
    } else {
        Bitmap.createScaledBitmap(
            bitmap,
            targetWidth,
            (bitmap.height * targetWidth) / bitmap.width,
            true
        )
    }

    val width = scaled.width
    val height = scaled.height
    val widthBytes = (width + 7) / 8

    val pixels = IntArray(width * height)

    scaled.getPixels(
        pixels,
        0,
        width,
        0,
        0,
        width,
        height
    )

    val output = ByteArrayOutputStream(
        widthBytes * height + 16
    )

    var y = 0

    while (y < height) {
        val chunkHeight = minOf(
            CHUNK_HEIGHT,
            height - y
        )

        writeGsV0Chunk(
            output = output,
            pixels = pixels,
            width = width,
            startY = y,
            height = chunkHeight,
            widthBytes = widthBytes
        )

        y += chunkHeight
    }

    if (scaled !== bitmap) {
        scaled.recycle()
    }

    return output.toByteArray()
}

private fun writeGsV0Chunk(
    output: ByteArrayOutputStream,
    pixels: IntArray,
    width: Int,
    startY: Int,
    height: Int,
    widthBytes: Int
) {
    // GS v 0
    output.write(0x1D)
    output.write(0x76)
    output.write(0x30)
    output.write(0x00)

    // العرض بالبايت
    output.write(widthBytes % 256)
    output.write(widthBytes / 256)

    // الارتفاع
    output.write(height % 256)
    output.write(height / 256)

    for (row in 0 until height) {
        val rowStart = (startY + row) * width

        var value = 0
        var bitCount = 0

        for (x in 0 until width) {
            val pixel = pixels[rowStart + x]

           

           val red = (pixel shr 16) and 0xFF
val green = (pixel shr 8) and 0xFF
val blue = pixel and 0xFF

// تحويل إلى إضاءة تقريبية مع زيادة وضوح النصوص
val gray =
    (red * 30 + green * 59 + blue * 11) / 100

val darknessThreshold = 205

value = (value shl 1) or if (gray < darknessThreshold) 1 else 0
            bitCount++

            if (bitCount == 8) {
                output.write(value)
                value = 0
                bitCount = 0
            }
        }

        if (bitCount > 0) {
            output.write(value shl (8 - bitCount))
        }
    }

}
}
