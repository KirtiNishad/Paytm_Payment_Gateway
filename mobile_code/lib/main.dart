import 'package:flutter/material.dart';
// import 'package:paytm_allinonesdk/paytm_allinonesdk.dart';
import 'package:paytmpayments_allinonesdk/paytmpayments_allinonesdk.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

void main() {
  runApp(PaytmPaymentApp());
}

class PaytmPaymentApp extends StatelessWidget {
  const PaytmPaymentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Paytm Payment Gateway',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: PaymentScreen(),
    );
  }
}

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  _PaymentScreenState createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final TextEditingController _amountController = TextEditingController();
  bool _isLoading = false;

  // Replace these with your actual credentials
  final String mid = "HxvWtM76246328050922";
  final String merchantKey = "ontvMn4Q1uaKFwHW";
  final String website = "WEBSTAGING"; // WEBSTAGING for testing, WEBSITE for production
  final String callbackUrl = "https://securegw-stage.paytm.in/theia/paytmCallback?ORDER_ID=";

  // Testing environment - change to production for live
  final bool isProduction = false;

  Future<String?> generateTxnToken(String orderId, String amount) async {
    try {
      final response = await http.post(
        Uri.parse('https://127.0.0.1:4040/api/generate-token'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'orderId': orderId,
          'amount': amount,
          'customerId': 'CUST_${DateTime.now().millisecondsSinceEpoch}',
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['txnToken']; // Return the token from backend
      } else {
        print('Error: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Exception: $e');
      return null;
    }
  }

  void initiatePayment() async {
    if (_amountController.text.isEmpty) {
      _showSnackBar('Please enter amount');
      return;
    }

    setState(() => _isLoading = true);

    try {
      String orderId = "ORDER_${DateTime.now().millisecondsSinceEpoch}";
      String amount = _amountController.text;

      // Get token from backend
      String? txnToken = await generateTxnToken(orderId, amount);

      if (txnToken == null) {
        setState(() => _isLoading = false);
        _showSnackBar('Failed to generate token');
        return;
      }

      // Start Paytm payment with real token
      var response = PaytmPaymentsAllinonesdk().startTransaction(
        mid,
        orderId,
        amount,
        txnToken, // Real token from backend
        callbackUrl + orderId,
        isProduction,
        false,
      );

      response.then((value) {
        setState(() => _isLoading = false);
        _handlePaymentResponse(value);
      }).catchError((error) {
        setState(() => _isLoading = false);
        _showSnackBar('Payment failed: $error');
      });

    } catch (e) {
      setState(() => _isLoading = false);
      _showSnackBar('Error: $e');
    }
  }

  void _handlePaymentResponse(dynamic response) {
    if (response != null) {
      String status = response['STATUS'] ?? 'FAILED';
      String orderId = response['ORDERID'] ?? '';
      String txnId = response['TXNID'] ?? '';

      if (status == 'TXN_SUCCESS') {
        _showSuccessDialog('Payment Successful!',
            'Order ID: $orderId\nTransaction ID: $txnId');
      } else if (status == 'TXN_FAILURE') {
        _showErrorDialog('Payment Failed',
            'Order ID: $orderId\nPlease try again.');
      } else {
        _showErrorDialog('Payment Pending',
            'Order ID: $orderId\nStatus: $status');
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showSuccessDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 10),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error, color: Colors.red),
            SizedBox(width: 10),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Paytm Payment Gateway'),
        elevation: 2,
      ),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.payment,
              size: 80,
              color: Colors.blue,
            ),
            SizedBox(height: 30),
            Text(
              'Enter Payment Amount',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 30),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Amount (INR)',
                prefixIcon: Icon(Icons.currency_rupee),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
            ),
            SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _isLoading ? null : initiatePayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? CircularProgressIndicator(color: Colors.white)
                    : Text(
                  'Pay Now',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            SizedBox(height: 20),
            Container(
              padding: EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange[200]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.orange[700]),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Make sure to implement backend token generation for production',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange[900],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }
}