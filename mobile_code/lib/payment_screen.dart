import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:paytm_demo/generate_txn_token.dart';
import 'package:paytmpayments_allinonesdk/paytmpayments_allinonesdk.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String mid = "", orderId = "", amount = "", txnToken = "";
  String result = "";
  bool isStaging = false;
  bool isApiCallInprogress = false;
  String callbackUrl = "";
  bool restrictAppInvoke = false;
  bool enableAssist = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Card(
        child: SingleChildScrollView(
          child: Container(
            margin: EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  margin: EdgeInsets.all(16),
                  child: ElevatedButton(
                    onPressed: () {
                      _startTransaction();
                    },
                    child: Text('Start Transcation'),
                  ),
                ),
                Container(
                  alignment: Alignment.bottomLeft,
                  child: Text("Message : "),
                ),
                Container(
                  child: Text(result),
                ),
              ],
            ),
          ),
        ),
      )
    );
  }

  String generateOrderId() {
    print("Order Id ======> ORDER_${DateTime.now().millisecondsSinceEpoch}");
    return "ORDER_${DateTime.now().millisecondsSinceEpoch}";
  }

  Future<void> _startTransaction() async {
    final paytmData = await GenerateTxnToken.generateToken();
    // if (txnToken.isEmpty) {
    //   return;
    // }
    try {
      var response = PaytmPaymentsAllinonesdk().startTransaction(
        paytmData["mid"],
        paytmData["orderId"],
        paytmData["amount"],
        paytmData["txnToken"],
        paytmData["callbackUrl"],
        paytmData["isStaging"],
        true,
      );
      response.then((value) {
        print("Result =============> ");
        print(value);
        setState(() {
          result = value.toString();
        });
      }).catchError((onError) {
        if (onError is PlatformException) {
          setState(() {
            result = "${onError.message} \n  ${onError.details}";
          });
        } else {
          setState(() {
            result = onError.toString();
          });
        }
      });
    } catch (err) {
      result = err.toString();
    }
  }
}
