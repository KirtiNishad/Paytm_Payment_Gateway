const express = require('express');
const cors = require('cors');
const https = require('https');
const PaytmChecksum = require('paytmchecksum');

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Paytm Configuration
const PaytmConfig = {
  mid: process.env.PAYTM_MID || 'HxvWtM76246328050922',
  key: process.env.PAYTM_MERCHANT_KEY || 'ontvMn4Q1uaKFwHW',
  website: process.env.PAYTM_WEBSITE || 'WEBSTAGING',
  hostName: process.env.PAYTM_HOST || 'securegw-stage.paytm.in', // Use 'securegw.paytm.in' for production
  industryType: 'Retail',
  channelId: 'WAP',
};

// Generate Transaction Token
app.post('/api/generate-token', async (req, res) => {
  try {
    const { orderId, amount, customerId, mobile, email } = req.body;

    // Validation
    if (!orderId || !amount) {
      return res.status(400).json({
        success: false,
        message: 'Order ID and Amount are required',
      });
    }

    const paytmParams = {
      body: {
        requestType: 'Payment',
        mid: PaytmConfig.mid,
        websiteName: PaytmConfig.website,
        orderId: orderId,
        callbackUrl: `https://127.0.0.1:4040`,
        txnAmount: {
          value: amount.toString(),
          currency: 'INR',
        },
        userInfo: {
          custId: customerId || `CUST_${Date.now()}`,
        },
      },
    };

    // Add optional fields
    if (mobile) {
      paytmParams.body.userInfo.mobile = mobile;
    }
    if (email) {
      paytmParams.body.userInfo.email = email;
    }

    // Generate checksum
    const checksum = await PaytmChecksum.generateSignature(
      JSON.stringify(paytmParams.body),
      PaytmConfig.key
    );

    paytmParams.head = {
      signature: checksum,
    };

    // Request to Paytm
    const post_data = JSON.stringify(paytmParams);

    const options = {
      hostname: PaytmConfig.hostName,
      port: 443,
      path: `/theia/api/v1/initiateTransaction?mid=${PaytmConfig.mid}&orderId=${orderId}`,
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Content-Length': post_data.length,
      },
    };

    let response = '';

    const post_req = https.request(options, (post_res) => {
      post_res.on('data', (chunk) => {
        response += chunk;
      });

      post_res.on('end', () => {
        const result = JSON.parse(response);
        
        if (result.body.resultInfo.resultStatus === 'S') {
          res.json({
            success: true,
            txnToken: result.body.txnToken,
            orderId: orderId,
            amount: amount,
            mid: PaytmConfig.mid,
          });
        } else {
          res.status(400).json({
            success: false,
            message: result.body.resultInfo.resultMsg,
            error: result,
          });
        }
      });
    });

    post_req.on('error', (error) => {
      console.error('Error:', error);
      res.status(500).json({
        success: false,
        message: 'Failed to initiate transaction',
        error: error.message,
      });
    });

    post_req.write(post_data);
    post_req.end();

  } catch (error) {
    console.error('Error generating token:', error);
    res.status(500).json({
      success: false,
      message: 'Internal server error',
      error: error.message,
    });
  }
});

// Callback handler for Paytm response
app.post('/api/callback', async (req, res) => {
  try {
    const paytmChecksum = req.body.CHECKSUMHASH;
    delete req.body.CHECKSUMHASH;

    // Verify checksum
    const isVerified = PaytmChecksum.verifySignature(
      req.body,
      PaytmConfig.key,
      paytmChecksum
    );

    if (isVerified) {
      const orderId = req.body.ORDERID;
      const txnStatus = req.body.STATUS;
      const txnAmount = req.body.TXNAMOUNT;
      const txnId = req.body.TXNID;

      console.log('Payment Callback:', {
        orderId,
        txnStatus,
        txnAmount,
        txnId,
      });

      // Verify transaction status with Paytm
      const verificationResponse = await verifyPaymentStatus(orderId);

      if (verificationResponse.success) {
        // Update your database here
        // Example: await updateOrderStatus(orderId, txnStatus, txnId);

        res.json({
          success: true,
          message: 'Payment processed successfully',
          data: verificationResponse.data,
        });
      } else {
        res.status(400).json({
          success: false,
          message: 'Payment verification failed',
        });
      }
    } else {
      res.status(400).json({
        success: false,
        message: 'Checksum verification failed',
      });
    }
  } catch (error) {
    console.error('Callback error:', error);
    res.status(500).json({
      success: false,
      message: 'Error processing callback',
      error: error.message,
    });
  }
});

// Verify payment status
app.post('/api/verify-payment', async (req, res) => {
  try {
    const { orderId } = req.body;

    if (!orderId) {
      return res.status(400).json({
        success: false,
        message: 'Order ID is required',
      });
    }

    const result = await verifyPaymentStatus(orderId);
    res.json(result);
  } catch (error) {
    console.error('Verification error:', error);
    res.status(500).json({
      success: false,
      message: 'Error verifying payment',
      error: error.message,
    });
  }
});

// Helper function to verify payment status
async function verifyPaymentStatus(orderId) {
  return new Promise((resolve, reject) => {
    const paytmParams = {
      body: {
        mid: PaytmConfig.mid,
        orderId: orderId,
      },
    };

    PaytmChecksum.generateSignature(
      JSON.stringify(paytmParams.body),
      PaytmConfig.key
    ).then((checksum) => {
      paytmParams.head = {
        signature: checksum,
      };

      const post_data = JSON.stringify(paytmParams);

      const options = {
        hostname: PaytmConfig.hostName,
        port: 443,
        path: '/v3/order/status',
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'Content-Length': post_data.length,
        },
      };

      let response = '';

      const post_req = https.request(options, (post_res) => {
        post_res.on('data', (chunk) => {
          response += chunk;
        });

        post_res.on('end', () => {
          const result = JSON.parse(response);
          
          if (result.body.resultInfo.resultStatus === 'TXN_SUCCESS') {
            resolve({
              success: true,
              message: 'Transaction successful',
              data: result.body,
            });
          } else {
            resolve({
              success: false,
              message: result.body.resultInfo.resultMsg,
              data: result.body,
            });
          }
        });
      });

      post_req.on('error', (error) => {
        reject(error);
      });

      post_req.write(post_data);
      post_req.end();
    });
  });
}

// Health check endpoint
app.get('/health', (req, res) => {
  res.json({ status: 'OK', message: 'Paytm Payment Gateway API is running' });
});

// Start server
app.listen(PORT, () => {
  console.log(`🚀 Server running on port ${PORT}`);
  console.log(`Environment: ${PaytmConfig.hostName === 'securegw-stage.paytm.in' ? 'Staging' : 'Production'}`);
});

module.exports = app;