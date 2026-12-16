# What would a one-time €2.99 sale require and return?

Impatience Pro · Mac App Store · 17 December 2026

**For a German storefront example, €2.99 gives an estimated €1.76 per paid download under the standard Schedule 2 calculation, or €2.14 at the approved small business rate.** Verify the actual figure in App Store Connect before choosing the launch price. Germany illustrates an EU sale. The seller’s location, account status and demand are unknown.

## Compare the three prices

Assume a single full-price purchase with [Germany’s standard 19% VAT](https://www.gesetze-im-internet.de/ustg_1980/__12.html) included. [Exhibit B, section 1](https://developer.apple.com/support/downloads/terms/exhibits/Exhibits-to-Schedule-2-and-3-English.pdf#page=3) lists Germany among the storefronts where Apple collects and remits applicable transaction taxes. [Schedule 2, sections 3.2 and 3.4](https://developer.apple.com/support/downloads/terms/schedules/Schedule-2-and-3-English.pdf#page=4) provides the two commission scenarios below.

| What the buyer pays | Price excluding VAT | Proceeds at 30% commission | Proceeds at 15% commission |
| ---: | ---: | ---: | ---: |
| €1.99 | €1.67 | €1.17 | €1.42 |
| **€2.99** | **€2.51** | **€1.76** | **€2.14** |
| €4.99 | €4.19 | €2.94 | €3.56 |

Each estimate uses `customer price ÷ 1.19 × (1 − commission rate)`, rounded only at the end. At the same rate, €1.99 would need about 50% more purchases to match €2.99 in proceeds. €4.99 would need about 60% as many. These comparisons exclude refunds, payout adjustments, currency conversion, membership, operating costs and the seller’s own taxes.

- **Check the transaction type.** [Apple’s EU commission table](https://developer.apple.com/support/apps-in-the-eu/) lists 26% for sales processed through Apple In-App Purchase. That entry alone does not establish the rate for buying the app upfront. Check [the accepted terms](https://developer.apple.com/support/terms/), including [Attachment 14 §3.5](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/), and the specific paid app’s German proceeds before budgeting.
- **Check program status.** The [App Store Small Business Program](https://developer.apple.com/app-store/small-business-program/) requires approval. New developers may qualify. Existing developers must count their own and associated accounts’ prior-year proceeds against the US$1 million limit. Crossing the limit during the year changes the rate on subsequent sales.
- **Check the actual price points.** In App Store Connect, open **Apps → Impatience Pro → Pricing and Availability**. [Choose a base storefront](https://developer.apple.com/help/app-store-connect/manage-app-pricing/set-a-price/) and review automatic international prices or manual overrides. Verify the [tax category and estimated proceeds](https://developer.apple.com/help/app-store-connect/manage-app-information/set-a-tax-category/) under **All Prices and Currencies** for Germany. Confirm which candidates are selectable. After launch, check [financial reports](https://developer.apple.com/help/app-store-connect/getting-paid/view-payments-and-proceeds/) against the estimate.

## What the seller must confirm privately

1. **Identity and membership.** [Enroll with two-factor authentication](https://developer.apple.com/programs/enroll/). Individual and sole proprietor sellers display a personal legal name. An eligible organization displays its legal entity name and normally needs binding authority and a D‑U‑N‑S number. The [annual program fee](https://developer.apple.com/help/account/membership/program-enrollment/) is US$99 or a local price where offered. Check the actual renewal amount and whether membership is already funded. If the app bears that cost alone, divide the local annual fee by confirmed proceeds in the same currency and round up to estimate sales needed to cover membership.
2. **Agreement and payout.** The Account Holder must activate the [Paid Apps Agreement](https://developer.apple.com/help/app-store-connect/manage-agreements/sign-and-update-agreements/) under **Business → Agreements**. Complete the [bank account and required tax forms](https://developer.apple.com/help/app-store-connect/manage-tax-information/provide-tax-information/). Check [payment thresholds and any invoicing obligations](https://developer.apple.com/help/app-store-connect/getting-paid/overview-of-receiving-payments/).
3. **EU disclosure.** [Declare trader status](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/). For EU distribution, Apple verifies and publishes a trader’s address, phone number and email on the product page. Confirm the intended public contact details before submission. Keep identity documents, agreements and financial details off the public issue tracker.

## Voluntary support by channel

| Situation | What the rules mean for the decision |
| --- | --- |
| A paid customer wants to tip | [App Review §3.1.1](https://developer.apple.com/app-store/review/guidelines/#in-app-purchase) expressly allows tipping through in-app purchase currency. A voluntary StoreKit tip with no feature attached is the route to investigate if demand justifies a second payment flow. |
| A Store build links to Buy Me a Coffee | [Guidelines §§3.1.1(a) and 3.2.1(vii)](https://developer.apple.com/app-store/review/guidelines/#business) distinguish regional purchase links from voluntary gifts between individuals where the recipient gets 100% and no digital benefit is involved. [Buy Me a Coffee charges a 5% platform fee](https://help.buymeacoffee.com/en/articles/8105744-how-to-calculate-charges-on-your-payment), so do not rely on that gift exception. A US storefront allowance cannot be assumed in Germany. If treated as a digital offer, [EU rules](https://developer.apple.com/support/payment-options-on-the-app-store-in-the-eu/) can require an entitlement, eligible OS, disclosures, transaction reporting and fees. Confirm the exact flow with Apple before including it. |
| A separate direct download asks for support | Apple distinguishes [direct Mac distribution and notarization](https://developer.apple.com/documentation/technologyoverviews/distribution) from App Review. A passive link on the direct download page or in that edition’s About window is a separate option. Verify payment provider terms, fees and local obligations before enabling it. Keep the link separate from the Store edition. |
| A notification asks for money | For either edition under [the program agreement, Attachment 1 §§2.1–2.3](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/), promotional local and push notifications need explicit in-app consent and an in-app opt-out. Unsolicited or excessive notifications are prohibited. [App Review §§2.5.16, 2.5.18 and 4.5.4](https://developer.apple.com/app-store/review/guidelines/) add relevance, advertising and push constraints. Ordinary notification permission alone is insufficient. |

**The simplest option** is one upfront purchase with no further payment request in the paid app. If a separate free edition survives, compare a passive support link with silence. The price and support policy remain open decisions.
