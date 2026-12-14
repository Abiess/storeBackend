# Bau | باو — WhatsApp verification for artisan onboarding

The current registration is a local demo. Keep it separate from the live flow and never accept a simulated confirmation on the server.

- Use the existing markt.ma WhatsApp Cloud API transport, after confirming its sender and availability. Do not reuse the public cash-on-delivery verification endpoint or accept its verification IDs.
- The user explicitly requests a code on WhatsApp; normalize Moroccan numbers to +212, and choose the approved French or Arabic Meta authentication template with Copy Code. The server calls Meta. No credentials in Flutter; no fallback to simulated sends or plain-text messages.
- Issue a dedicated registration challenge tied to the normalized number and purpose. Use a short-lived single-use code, store only a protected verifier, throttle both send and check requests, cap retries, invalidate on resend, and never log codes or full numbers. Consume the verified result when creating a pending private profile.
- Phone verification proves access to the number, not business credentials. Keep the number private by default and require separate manual approval for directory visibility.
- Start with a Meta test sender and explicitly allowed test recipient. Verify both templates, successful and expired codes, retries, and that no profile enters the public search. No production activation until provider setup and privacy disclosures are ready.

Official reference: https://developers.facebook.com/docs/graph-api/reference/whats-app-business-account/upsert_message_templates/
