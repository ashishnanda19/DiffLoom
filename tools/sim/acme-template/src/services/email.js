const sendgrid = require("@sendgrid/mail");
const { config } = require("../config");

sendgrid.setApiKey(config.sendgridKey);

async function sendWelcome(user) {
  return sendgrid.send({
    to: user.email,
    from: "hello@acme.example",
    subject: "Welcome to Acme",
    text: `Hi ${user.name}, thanks for signing up.`,
  });
}

module.exports = { sendWelcome };
