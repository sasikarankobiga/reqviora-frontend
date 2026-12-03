# Chrome UI smoke

The isolated workflow also drives the actual Flutter web application in Chrome using the Flutter integration_test SDK. A disposable account is registered and verified through real HTTP and the test SMTP mailbox. The browser test enters credentials and mandatory email OTP through the app widgets, waits for the authenticated dashboard, creates a project through its dialog, and checks the persisted project through the API. The test only accepts the fixed loopback backend and is enabled explicitly in CI.

This is a focused browser smoke, not full coverage of every builder step, payment flow, provider or administrative screen. A successful browser execution is required before claiming browser coverage. Live third-party API testing and production deployment remain separate release gates.
