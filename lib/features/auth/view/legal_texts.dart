// Drafts: have them checked by a lawyer before customers register. Still
// missing: the legal name and address of the company, the law that applies,
// prices and payment, and a privacy policy.

/// Saved with each registration. Change it whenever a text changes, here and in
/// the admin panel's app.js.
const termsVersion = "2026-12-30-draft";

typedef LegalSection = ({String title, String text});

const termsTitle = "Terms and Conditions";
const disclaimerTitle = "Disclaimer";

List<LegalSection> termsFor({required bool company}) => [
      (
        title: "1. The service",
        text: "Aqvion AI is an application for managing Linux servers. You "
            "connect it to servers that you choose.",
      ),
      (
        title: "2. Your account",
        text: "Give correct details when you register, keep your password "
            "secret and tell us if someone else has used your account.",
      ),
      if (company)
        (
          title: "3. Company accounts",
          text: "You must be allowed to register the company. Its admins add "
              "users, groups, servers and keys, and decide who gets access. "
              "The account starts after our approval.",
        )
      else
        (
          title: "3. Free trial",
          text: "The trial is for one person, lasts 14 days and allows up to 2 "
              "servers. It starts after you confirm your email. When it ends, "
              "connecting stops until you upgrade.",
        ),
      (
        title: "4. Allowed use",
        text: "Use Aqvion AI only with servers that you own or are allowed to "
            "manage. Don't use it to attack, disturb or enter other systems, "
            "or for anything illegal.",
      ),
      (
        title: "5. Keys and data",
        text: "You remain the owner of your keys, servers and data. You are "
            "responsible for replacing a key that others may have seen.",
      ),
      (
        title: "6. Blocking and ending",
        text: "You can stop using Aqvion AI at any time. We may block an "
            "account that breaks these terms or puts others at risk.",
      ),
      (
        title: "7. Changes",
        text: "The application and these terms may change. We tell you about "
            "important changes before they apply.",
      ),
    ];

List<LegalSection> disclaimerFor({required bool company}) => [
      (
        title: "Real servers",
        text: "Aqvion AI works on your real servers. Commands, deleted files "
            "and stopped services take effect at once and often can't be "
            "undone.",
      ),
      (
        title: "Backups",
        text: "Keep your own backups. Aqvion AI does not back up your servers.",
      ),
      if (company)
        (
          title: "Your users",
          text: "Your company is responsible for whom its admins give access "
              "to, and for what its users do on the servers.",
        )
      else
        (
          title: "For testing",
          text: "The trial is meant for testing, not for important production "
              "servers.",
        ),
      (
        title: "No guarantee",
        text: "We can't promise that Aqvion AI is always available or free of "
            "errors.",
      ),
      (
        title: "Liability",
        text: "As far as the law allows, we are not responsible for lost data, "
            "downtime or other damage from using Aqvion AI.",
      ),
    ];
