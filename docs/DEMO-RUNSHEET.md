# EquipCare 360 — demo runsheet

A rehearsal sheet, not a description. Everything here was run against the org on
**3 December 2026** and the numbers are what came back.

It replaces the timings in [Part 11](PART-11-Documentation-Demo.md), Step 11.4, which
were written before anyone tried to perform them. Three scenes in that version could not
be performed at all — see **What changed, and why** at the bottom.

---

## Before the first rehearsal — once

```powershell
sf apex run --file scripts/apex/demo_prepare.apex --target-org equipcare
```

This activates **Karan Malhotra** and sets the administrator's Manager field to him. Both
are needed before the approval scene will work, and both stay true afterwards.

Expected output:

```
Salesforce licences: 3 of 4 used, 1 free
Activated Karan Malhotra
PRATHURU MANASWINI Manager -> Karan Malhotra
approver ......... Karan Malhotra (active: true)
```

> **Why the administrator submits, and not Ananya Rao.** This Developer Edition has four
> Salesforce licences and three are permanently used. That leaves exactly one seat, and
> Salesforce will not route an approval to an inactive user — so the submitter and the
> approver cannot both be personas. The administrator submits, Karan approves. The claim
> being demonstrated is unchanged and still true: **the approver is the submitter's
> Manager field, not a hard-coded user.**

## Before every run — including the real one

```powershell
sf apex run --file scripts/apex/demo_reset.apex --target-org equipcare
```

It deletes only what a demo run creates, keyed on "created today". Seeded data is never
touched, so the Part 4 numbers and the Part 9 dashboard survive. It is safe to run twice.

**Do not start until the READY block reads like this:**

| Line | Expected | If it is wrong |
|---|---|---|
| `machines` | 20 | Reload the Part 4 data |
| `readings` | 30 | Reload the Part 4 data |
| `AMCs due by …` | 4 or 5 | **0 means regenerate the sample data** — see Shelf life |
| `low-stock parts` | 2 | Re-run the reset |
| `SP-014 stock` | 3 | Re-run the reset |
| `EQ-1001 health` | Healthy | Re-run the reset |
| `EQ-1001 quote discount` | 0.00 | Re-run the reset |
| `EQ-1005 breakdowns/90d` | **2** | **The 9:00 scene will not fire** — see Shelf life |
| `EQ-1007 breakdowns/90d` | 3 | Seeded; leave it |
| `open Quality Reviews` | 1 | Seeded; leave it |

Then: browser zoom 110%, notifications off, one window on the app and a second ready for
Login As.

---

## The runsheet

Times are **elapsed**, not durations. Glance at a clock at each bold minute; if you are
more than 45 seconds past it, cut the detail in that row and move on. The slack is in the
last two rows by design.

| At | Scene | Do | Say | Budget |
|---|---|---|---|---|
| **0:00** | Open | App home, architecture diagram | "EquipCare 360 connects sales, contracts, service and machine health in one system." | 0:45 |
| **0:45** | Machine 360 | **EQ-1001** → QR code → **Timeline** tab | "Every machine carries a QR label and its whole history in one timeline — installation, warranty, contracts, visits, breakdowns." | 1:15 |
| **2:00** | Warranty → AMC | Warranty end **31 Dec 2026**; the renewal Opportunity the scheduled Flow created; the quote at **₹60,000** | "The system noticed the warranty ending. The price is Apex: 6% of the model's list price of ₹10,00,000 — not the discounted sale value — for a machine under two years old." | 1:15 |
| **3:15** | Discount | On the quote set **Discount Percent = 12**, Submit for Approval. Status → **Needs Review** | "Above 10% it stops being the sales person's decision." | 1:00 |
| **4:15** | Approval | **Login As Karan Malhotra**, open the approval, Approve. Status → **Approved** | "The approver is the submitter's Manager field, not a hard-coded user. Change who reports to whom and the routing follows." | 1:15 |
| **5:30** | Routing | Back as admin. On **EQ-1009** press **Log a Breakdown**, pick "Will not start" and "Stopped", submit → **Engineer Assignment Board** → **Assign** | "Nobody types a priority. They say the machine has stopped and the flow decides. The case lands in a queue, and the board ranks engineers: 40% skill, 30% availability, 20% location, 10% workload." | 1:30 |
| **7:00** | Repeat failure | Show **EQ-1007** already flagged, with its Quality Review case | "Three failures inside 90 days. This one came from the machine's real history." | 0:45 |
| **7:45** | …fire it live | On **EQ-1005** raise one Breakdown. Flag ticks, Quality Review case appears | "That was its third. The flag and the review case are automatic — and the thresholds are Custom Metadata, so an admin changes them without code." | 1:15 |
| **9:00** | Health | EQ-1001 **Health** tab → **Normal**, then **Abnormal** | "Simulated IoT reading. The score drops into the red and a Preventive Maintenance case appears." | 1:15 |
| **10:15** | Parts | Add a Service Part Usage of **SP-014** → **Inventory Desk** | "Using a part writes a stock transaction, reduces stock, and trips the low-stock alert." | 0:45 |
| **11:00** | Security | **Login As Manaswini Prathuru**: only her cases, no AMC tab, no dashboard | "Least privilege, enforced by sharing rules and permission sets." | 0:45 |
| **11:45** | Close | **Executive Dashboard**, then filter by **Region** | "Revenue, renewals due, SLA breaches and repeat-failure models — one region or all." | 0:45 |
| **12:30** | — | Stop talking | | |

**It is 12:30, not 12:00.** That is deliberate: the honest total with the approval scene
performed rather than described. If you need to be under twelve minutes, cut the 7:00 row
(EQ-1007 as pre-existing evidence) and open the dashboard while still talking — that
recovers about 50 seconds.

### The two scenes most likely to run long

- **5:30, the assignment board.** The ranking explanation is four numbers. Say them once,
  press Assign, move on. Do not narrate the engineer list.
- **9:00, health.** Press **Normal** first so the contrast lands, but do not wait for the
  page to settle twice — the second press can go in while you are still talking.

---

## Self-scoring — rehearse twice, mark each honestly

| | Run 1 | Run 2 |
|---|---|---|
| Finished under 12:30 | ☐ | ☐ |
| Every automatic thing fired first time | ☐ | ☐ |
| Did not read from the screen | ☐ | ☐ |
| Said the EQ-1005 flag was coming **before** it appeared | ☐ | ☐ |
| Recovered without apologising when something lagged | ☐ | ☐ |

The fourth line is the one that separates a demo from a tour. Announce the outcome, then
cause it. If you press first and explain after, the audience has already looked away.

---

## If something fails live

Say what should have happened, show the record that proves it did before, move on. Do not
debug in front of anyone — evaluators mark recovery, not perfection.

| If this fails | Show this instead |
|---|---|
| EQ-1005 flag does not tick | EQ-1007, already flagged, with case 00001042 |
| Assignment throws `INACTIVE_OWNER_OR_USER` | Four of five engineers are deactivated by the licence ceiling — say so; it is a known limitation in Part 11 |
| Approval does not route | The transcript from `part5_prove_approval.apex` |
| A page renders blank | Open a fresh tab. It is the Lightning session cache, not the metadata |

---

## Shelf life — this demo ages

Two scenes depend on dates drifting past, and **both break quietly** rather than loudly.

| Scene | Depends on | Stops working after | Fix |
|---|---|---|---|
| 7:45, the live flag | EQ-1005's breakdowns of **3 Oct** and **12 Nov 2026** both being inside 90 days | **1 January 2027** | Re-run `scripts/data/make_equipcare_data.py` and reload |
| 2:00, the renewal | AMC end dates inside the next 90 days | Gradually through 2027 | Same |

The reset script reports both, which is why its READY block is worth reading rather than
skimming. `EQ-1005 breakdowns/90d` showing **1** instead of 2 is the early warning.

---

## What changed, and why

Rehearsing this on paper turned up three scenes in Step 11.4 that could not have been
performed, and one that would have spoiled its own reveal.

**1. The approval process had never run — not once.** `ProcessInstance` was empty for the
whole life of the project. Its entry criteria read `Quote.Discount`, a standard field that
is a **read-only roll-up of QuoteLineItem discounts** — and this project prices AMCs in
`Proposed_Amount__c` and has no quote line items at all. So the field was always 0, the
criteria `> 10` could never be met, and nothing ever entered the process. It was deployed,
active, and unreachable. Part 5 had marked it done; Part 12's week-3 gate claimed it
routed to the Manager. Neither was ever true.

The fix is a custom `Quote.Discount_Percent__c` that the criteria now read, which is how
this project already handles money on a Quote. Proved end to end by
`scripts/apex/part5_prove_approval.apex`: submitted → **Pending** → status **Needs
Review** → routed to the manager → approved → status **Approved**, then reverted.

**2. Ananya Rao could not have submitted it.** One free licence, and an approval will not
route to an inactive approver. Both personas cannot be active at once, so the
administrator submits and Karan approves.

**3. EQ-1007 was the wrong machine for the live reveal.** All three of its breakdowns are
*seeded*, so it arrives already flagged with its Quality Review case open — the reveal
would have been over before the scene started. **EQ-1005** has exactly two seeded
breakdowns, so the third one fires the flag in front of the audience. EQ-1007 is now the
"here is one from the real history" beat just before it.

**4. The approval could not have been approved on screen.** The **Approval History** related
list was not on the Quote page layout. The approval submitted and routed correctly, but there
was nowhere on the record to see the pending item or press Approve — the 4:15 scene would have
died in front of the audience. The related list was added to the layout on 4 December 2026 and
the whole scene was then performed in the UI end to end.

**5. The breakdown is now raised through a screen flow.** `SCR_Log_Breakdown` was built on
4 December 2026 and the 5:30 scene uses it instead of the New Case form. It costs no extra
time, it closes the one remaining "never built" milestone worth real marks, and it gives the
scene a better line: the caller answers *has it stopped?* and the flow derives the Priority
the SLA rule runs on. If the flow fails live, raise the case from the Cases tab and say what
it would have done — the routing scene after it is unaffected.

**6. Two reset-checklist lines were wrong.** "1 EQ-1007 breakdown before the demo" — the
seed loads three. "Engineers' skill records marked available" — ES-0010 is seeded
unavailable *on purpose*, to make the availability weighting visible on the assignment
board. Setting it available would quietly flatten the 5:30 scene.
