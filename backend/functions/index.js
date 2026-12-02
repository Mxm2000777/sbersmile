const { onRequest } = require('firebase-functions/v2/https');

let api;

exports.api = onRequest({ cors: true, maxInstances: 5 }, (req, res) => {
  if (!api) {
    const { initializeApp } = require('firebase-admin/app');
    const { getAuth } = require('firebase-admin/auth');
    const { getFirestore } = require('firebase-admin/firestore');
    const { createApi } = require('./game');
    initializeApp();
    api = createApi(getFirestore(), getAuth());
  }
  return api(req, res);
});
