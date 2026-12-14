package com.example.accountant_app

import android.util.Log
import androidx.fragment.app.FragmentActivity
import com.theminesec.app.poslib.MsaPosApi
import com.theminesec.app.poslib.model.PosRequest
import com.theminesec.app.poslib.model.PosResponse
import com.theminesec.app.poslib.model.TransactionResponse
import java.math.BigDecimal

class TPayManager(
    private val activity: FragmentActivity
) {
    companion object {
        private const val TAG = "TPAY"
        private const val TPAY_PACKAGE_PROD = "com.minesec.tabadul"
      //  private const val TPAY_PACKAGE_PROD = "com.minesec.tabadul.stage"
    }

    private val msaPosApi = MsaPosApi(
        packageName = TPAY_PACKAGE_PROD,
     //   isUseMSA3 = false
    )

    private val transactionLauncher =
        activity.registerForActivityResult(
            msaPosApi.transactionContract()
        ) { response ->
            handlePaymentResponse(response)
        }

    private val enquiryByMessageIdLauncher =
        activity.registerForActivityResult(
            msaPosApi.enquiryTranStatusWithMessageIdContract()
        ) { response ->
            handleEnquiryResponse(response)
        }

    var onResult: ((Boolean, TransactionResponse?, String?) -> Unit)? = null

    var onEnquiryResult:
        ((Boolean, TransactionResponse?, String?, String?) -> Unit)? = null

    fun startPayment(
        amount: Double,
        referenceId: String
    ) {
        val cleanReference = referenceId.trim()

        require(amount > 0.0) {
            "Payment amount must be greater than zero"
        }

        require(cleanReference.isNotEmpty()) {
            "Payment reference is required"
        }

        Log.d(TAG, "Starting payment with posMessageId=$cleanReference")

        transactionLauncher.launch(
            PosRequest.Transaction.Sale(
                amount = BigDecimal.valueOf(amount),
                posMessageId = cleanReference,
                autoDismissResult = true
            )
        )
    }

    fun enquirePaymentByMessageId(
        posMessageId: String
    ) {
        val cleanReference = posMessageId.trim()

        if (cleanReference.isEmpty()) {
            onEnquiryResult?.invoke(
                false,
                null,
                "EMPTY_REFERENCE",
                "Payment reference is empty"
            )
            return
        }

        Log.d(TAG, "Enquiry payment by posMessageId=$cleanReference")

        enquiryByMessageIdLauncher.launch(
            PosRequest.EnquiryTranStatusWithMessageId(
                posMessageId = cleanReference
            )
        )
    }

    private fun handlePaymentResponse(
        response: PosResponse<*>
    ) {
        when (response) {
            is PosResponse.Success<*> -> {
                val data = response.data as? TransactionResponse

                if (data == null) {
                    onResult?.invoke(
                        false,
                        null,
                        "تعذر قراءة نتيجة الدفع من تطبيق Tabadul."
                    )
                    return
                }

                onResult?.invoke(true, data, null)
            }

            is PosResponse.Failed -> {
                onResult?.invoke(
                    false,
                    null,
                    "${response.rspCode}: ${response.rspMsg}"
                )
            }
        }
    }

    private fun handleEnquiryResponse(
        response: PosResponse<*>
    ) {
        when (response) {
            is PosResponse.Success<*> -> {
                val data = response.data as? TransactionResponse

                if (data == null) {
                    onEnquiryResult?.invoke(
                        false,
                        null,
                        "INVALID_RESPONSE",
                        "تعذر قراءة نتيجة الاستعلام من تطبيق Tabadul."
                    )
                    return
                }

                onEnquiryResult?.invoke(
                    true,
                    data,
                    response.rspCode,
                    response.rspMsg
                )
            }

            is PosResponse.Failed -> {
                onEnquiryResult?.invoke(
                    false,
                    null,
                    response.rspCode,
                    response.rspMsg
                )
            }
        }
    }
}
