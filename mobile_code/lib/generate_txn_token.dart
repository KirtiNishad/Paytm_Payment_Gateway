import 'dart:convert';
import 'package:http/http.dart' as http;

class GenerateTxnToken{
  static Future<Map<String, dynamic>> generateToken() async {
    final response = await http.post(
      Uri.parse("http://10.0.2.2:5000/generateTxnToken"), // Use your server URL
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "amount": "100.00",
        "customerId": "CUST_001",
      }),
    );

    final data = jsonDecode(response.body);

    var sendMap = {
      "mid": data["mid"],
      "orderId": data["orderId"],
      "amount": data["amount"],
      "txnToken": data["txnToken"],
      "callbackUrl": data["callbackUrl"],
      "isStaging": true,
    };

    print("Send Map =========> $sendMap");
    return sendMap;
  }
}