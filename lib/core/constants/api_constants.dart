class ApiConstants {
  static const String baseUrl = 'http://149.200.251.200:9090/rest';
  static const String baseUrlQR = 'http://149.200.251.200:9090';

 

     // URL Api
   // ProdIraq   ===> https://bwa.asimti.iq
  // Stage Iraq ===> https://stgbwa.asimti.iq
  // Dev 2 ===> http://172.16.3.79:8080
  // Test 2 ===> http://172.16.3.79:9090
  // Test Amman ===> http://149.200.251.200:9090


  static String get environment {
    if (baseUrl.contains('stgbwa.asimti.iq')) return 'STAGE';
    if (baseUrl.contains('bwa.asimti.iq')) return 'PROD';
    if (baseUrl.contains('bwa.infinite-tek.com') ||
        baseUrl.contains('http://172.16.3.79:8080')) {
      return 'DEV';
    }
    if (baseUrl.contains('149.200.251.200') ||
        baseUrl.contains('https://bwaqa.ppluspro.com')) {
      return 'TEST';
    }
    return 'UNKNOWN';
  }

  static String get environmentLabel {
    switch (environment) {
      case 'PROD':
        return 'Production';
      case 'STAGE':
        return 'STAGE';
      case 'DEV':
        return 'Development';
      case 'TEST':
        return 'Testing';
      default:
        return 'UNKNOWN';
    }
  }

  static const String authToken = '/auth/v1/auth/token';
  static String updateAppVersion(String version) => '/v1/apkRelease/ACC/$version';

  static const String accountDetail =
      '/collectormobileapi/v1/AccountDetail';
  static const String customerAccountDetails =
      '/pwsaccountantmobileapi/v1/accountant/GetCustomerAccountDetails';

  // Invoice payment API: https://bwa.infinite-tek.com:8443/rest
  static const String invoicePayment =
      '/collectormobileapi/v1/collectionbatch/Payment';

  // Other tabs: current Dio baseUrl + this path.
  static const String paymentReflect =
      '/pwsaccountantmobileapi/v1/accountant/PaymentReflect';

  static const String updatePosId =
      '/collectormobileapi/v1/collectionbatch/UpdatePOSId';
  static const String updateSendToPosFalse =
      '/collectormobileapi/v1/collectionbatch/UpdateSendToPOSToFalse';
  static const String checkPaymentStatus =
      '/collectormobileapi/v1/collectionbatch/CheckPaymentStatus';

  
}
