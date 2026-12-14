class PaymentErrorMapper {
  static String getMessage(String code, String? msg) {
    switch (code) {
      case "-1":
        return "انتهى مهلة العملية، يرجى المحاولة مرة أخرى";

      case "-2":
        return "تعذر التحقق من أمان الجهاز";

      case "-3":
        return "رمز تفعيل T Pay غير صحيح";

      case "-4":
        return "يرجى التحقق من الإتصال والمحاولة مرة اخرى";

      case "-13":
        if (msg?.contains("116") ?? false) {
          return "تعذر إتمام عملية الدفع لعدم كفاية الرصيد في البطاقة";
        }

        if (msg?.contains("117") ?? false) {
          return "الرقم السري للبطاقة غير صحيح. يُرجى التحقق منه وإعادة المحاولة.";
        }

        if (msg?.contains("123") ?? false) {
          return "تم تجاوز الحد المسموح للبطاقة";
        }

        if (msg?.contains('do not honor transaction') ?? false) {
          return 'تعذّر قبول عملية الدفع من البنك المصدر. يرجى التأكد من بيانات البطاقة أو استخدام بطاقة أخرى.';
        }

        if (msg?.contains('system malfunction') ?? false) {
          return 'حدث خلل تقني أثناء تنفيذ عملية الدفع. يرجى المحاولة مرة أخرى بعد قليل.';
        }
        //return msg.toString();

        return 'تعذّر إتمام عملية الدفع. يرجى المحاولة مرة أخرى.';

      case "-14":
        return "تم إلغاء العملية";

      case "-15":
        if (msg?.contains("-15: Transaction was aborted with some reasons, please try to get device status or do warmup - ADB is enabled") ?? false) {
          return "لا يمكن إتمام عملية الدفع أثناء اتصال جهاز الدفع عبر USB. يرجى فصل الاتصال والمحاولة مرة أخرى.";
        } else {
          return "انتهت المهلة الزمنية المسموح بها لإتمام عملية الدفع. يرجى إعادة المحاولة.";
        }
      case "-16":
        return "المبلغ تجاوز الحد المسموح";

      case "-17":
        return "نوع البطاقة غير مدعوم";

      case "-18":
        return "البطاقة غير صالحة أو منتهية الصلاحية";

      case "-19":
        return "تعذر قراءه بيانات البطاقة";

      case "-20":
        return "تم إزالة البطاقة قبل اكتمال عملية القراءة";

      case "-22":
        return "الجهاز غير مفعل على T Pay";

      case "-23":
        return "بيانات الدفع غير صحيحة";

      case "-100":
        return "حدث خطأ غير متوقع اثناء الدفع";

      default:
        return msg ?? "حدث خطأ أثناء الدفع";
    }
  }
}
