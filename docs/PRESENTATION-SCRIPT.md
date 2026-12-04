# EquipCare 360 — 10-minute presentation

**For:** a Platform Developer I level audience. Explains *what* was built and *why that
choice*, not framework internals.

**How to use this.** Each slide has three parts: **SAY** is the script — speak it, don't read
it word for word; **SHOW** is what's on the slide; **IF ASKED** is the one follow-up question
most likely to come, with a short answer. Timings are cumulative. Thirteen slides in ten
minutes averages 45 seconds each — slides 4, 5 and 7 are the long ones, the rest are quick.

**Two rules for the day.** Say the number, not "a lot" — numbers are what make it sound real.
And if you don't know, say "I'd have to check" — it costs you nothing and guessing costs you
a lot.

---

## Slide 1 — Title (0:00–0:30)

**SHOW**
> # EquipCare 360
> ### Industrial Equipment Service & Maintenance CRM
> Built on Salesforce Platform · Developer Edition
>
> *[Your name] · [Batch] · [Date]*

**SAY**

"Good morning. I'm [name], and I built EquipCare 360 — a CRM for a company that sells
industrial machines and then maintains them for years afterwards.

The interesting thing about that business is that the sale is the small part. A machine sells
once; it then gets serviced, breaks down, needs spare parts and carries a maintenance contract
for the next ten years. So the whole system is about what happens *after* the sale.

I'll cover the data model, the automation, the security model, and what I got wrong and fixed.
Ten minutes."

**IF ASKED** — *"Why this domain?"* → "I wanted a domain where one record has a long life and
lots of children hanging off it, because that's what makes the data model interesting."

---

## Slide 2 — The business problem (0:30–1:15)

**SHOW**
> **ABC Industries sells machines. Then what?**
>
> | Without a system | What it costs |
> |---|---|
> | Breakdowns tracked in email | No SLA, no history |
> | Service visits on paper | No cost per machine |
> | Contracts in a spreadsheet | Renewals missed |
> | Spare parts counted by hand | Stock-outs mid-repair |
>
> **One machine. Ten years. Everything attached to it.**

**SAY**

"Here's the problem. ABC Industries sells compressors, pumps, CNC machines. Once a machine is
installed, everything that happens to it is tracked somewhere different — breakdowns in email,
service visits on paper, contracts in a spreadsheet.

So nobody can answer simple questions. Is this machine profitable? Has it broken down before?
Does it still have a contract? The information exists, it's just not in one place.

EquipCare 360 puts the *installed machine* at the centre, and hangs everything else off it."

**IF ASKED** — *"Is this a real company?"* → "No, it's a scenario from the project brief. The
data is generated, but it's realistic — twenty machines across three regions."

---

## Slide 3 — Data model (1:15–2:30) ⏱ *long slide*

**SHOW** — the ERD. Highlight these four relationships:
> **17 objects. The relationships are the design.**
>
> ```
> Account ──< Installed_Machine__c >── Machine_Model__c
>                     │
>      ┌──────────────┼──────────────┬─────────────┐
>      │              │              │             │
>  Machine_        Service_       AMC_          Case
>  Reading__c      Visit__c      Contract__c
>  (M-D)           (M-D)         (Lookup)      (Lookup)
>                     │
>              Service_Part_Usage__c  ← junction
>                     │
>              Spare_Part__c
> ```

**SAY**

"Seventeen objects, plus a custom metadata type for the health thresholds. I won't list them — what matters is *why* each relationship is the type it
is, because that's the actual design decision.

**Machine Reading is Master-Detail to the machine.** A sensor reading has no meaning on its
own — if you delete the machine, the readings should go with it. Master-Detail also gives me
roll-up summary fields, so I can total costs up onto the machine without writing code.

**AMC Contract is a Lookup, not Master-Detail.** A contract is a commercial document. It has
its own life — it survives the machine being re-pointed, and legally you don't delete it just
because the machine went. That's the distinction I'd give in one line: *Master-Detail when the
child is meaningless alone, Lookup when it has independent value.*

**Service Part Usage is a junction object** — two Master-Details, one to the service visit and
one to the spare part. It also stores the cost at the time the part was fitted, not a lookup
to today's price. So when a part's price changes next year, my history doesn't silently
change with it."

**IF ASKED** — *"Why not a formula for the cost?"* → "Because a formula recalculates. The cost
at time of use has to be frozen, or last year's profit figures change every time a price
updates."

---

## Slide 4 — Fields and the data layer (2:30–3:15)

**SHOW**
> **Formula · Roll-up · Validation**
>
> | Field | Type | Why |
> |---|---|---|
> | `Region__c` | Formula (text) | Derived from the account — never typed twice |
> | `Total_Parts_Cost__c` | Roll-up summary | Sums child usage, no code |
> | `Profit__c` | Formula | Sale value − labour − parts |
> | `Warranty_Status__c` | Formula | In Warranty / Expired, from a date |
>
> **4 validation rules** · **Machine code must be `EQ-nnnn`**

**SAY**

"A few field choices worth calling out.

**Region is a formula field**, not a picklist someone fills in. It reads through to the
account's state. That means it can never be wrong, and it can never disagree with the account
— which is the point of a formula field: data you *derive* rather than data you *store*.

One nice side effect — you can group a report by a formula field, even though SOQL can't
`GROUP BY` one. My regional demand report does exactly that.

**Total Parts Cost is a roll-up summary**, so the machine's running cost maintains itself with
no Apex at all. That's the declarative-first rule I followed throughout: if a roll-up or a
formula does it, don't write code.

**Validation rules** stop bad data at the door — machine codes have to match `EQ-` and four
digits, a contract can't end before it starts, stock can't go negative."

**IF ASKED** — *"Formula vs roll-up — when do you use which?"* → "Formula works across fields
on the same record or up to a parent. Roll-up aggregates *down* from children, and needs
Master-Detail."

---

## Slide 5 — Automation: Flow vs Apex (3:15–4:45) ⏱ *long slide*

**SHOW**
> **The rule I used: Flow unless it can't.**
>
> | Flow (11) | Apex (3 triggers, 6 services) |
> |---|---|
> | Stamp fields on save | Multi-object calculations |
> | Route cases to a queue | Looping over related records |
> | Escalate after 4 hours | Anything needing bulk logic |
> | Create a renewal 90 days out | Health scoring, pricing |
>
> **Why:** an admin should be able to change a threshold without a developer.

**SAY**

"Automation. I used both Flow and Apex, and I had one rule for choosing: **Flow unless it
can't**.

Flow for anything an administrator should be able to change without calling a developer.
Stamping a field, routing a case to a queue, escalating after four hours, raising a renewal
opportunity ninety days before a contract ends — those are all Flows. If the business says
'make it three hours', an admin opens Flow Builder and changes a number.

Apex for the things Flow genuinely can't do well — calculations across several objects,
looping over related records, anything that has to handle two hundred records at once.

**Three triggers, one per object, and each trigger is one line.** It just calls a handler
class. All the logic lives in service classes underneath. Two reasons: Salesforce gives no
guarantee about what order two triggers on the same object run in, so having one means never
needing that guarantee — and because the logic is in a service, my nightly batch job calls the
*same* method the trigger calls. The nightly run isn't a second copy of anything.

I also built one **screen flow** — 'Log a Breakdown'. A call handler picks the symptom and how
bad it is, and the flow derives the priority. That's deliberate: the person on the phone knows
the machine has stopped, but they don't know whether that's a High or a Medium. So I ask them
what they know and compute what they don't."

**IF ASKED** — *"Why one trigger per object?"* → "Order of execution. If you have two triggers
on Case, Salesforce doesn't promise which runs first, and that's a bug you find in production."

---

## Slide 6 — Record types: the fork (4:45–5:30)

**SHOW**
> **3 Case record types — and the bug that justified them**
>
> | Record type | Raised by | SLA? |
> |---|---|---|
> | Breakdown | Phone call → screen flow | **Yes**, 4 hours |
> | Preventive Maintenance | Nightly health score | No |
> | Quality Review | 3 failures in 90 days | No |
>
> **Found:** the SLA flow fired on *every* case with a machine.
> **7 recorded breaches → 4 were false.**

**SAY**

"This one's worth a minute because it's the best thing I found.

Three different things create cases: a phone call, the nightly health check, and the
repeat-failure rule. I gave each one a record type.

While I was doing that, I checked whether anything actually behaved differently — and found
that my SLA escalation flow was firing on *every* case that had a machine attached. So a
preventive maintenance case that the batch job raised at two in the morning was being
escalated after four hours, exactly like a customer-down breakdown. Nobody was waiting on it.

Nothing errored. Nothing logged. The reports just quietly carried the wrong numbers. Seven
cases were flagged as SLA breaches — **four of them were false**. My breach report and my
dashboard had been overstating by more than double.

The fix is in the record types themselves: the Breakdown type uses a support process where
'Escalated' exists, and the scheduled-work types use one where it doesn't. So preventive work
*can't* be escalated — not because someone remembers not to, but because there's nowhere for
it to go."

**IF ASKED** — *"How did you find it?"* → "By asking whether the record types were actually
worth adding. I was about to write 'nothing forks by record type' — checking that was what
turned it up."

---

## Slide 7 — Security model (5:30–6:45) ⏱ *long slide*

**SHOW**
> **Four layers, narrowing down**
>
> ```
> 1. Object      — can you see Cases at all?        (permission set)
> 2. Field       — can you see Sale Value?          (FLS)
> 3. Record      — WHICH machines?                  (OWD + sharing rules)
> 4. Code        — does Apex respect all of it?     (WITH USER_MODE)
> ```
>
> **5 personas · 7 permission sets · OWD Private on anything with money on it**
>
> *Engineer sees the machine. Not what it cost.*

**SAY**

"Security is four separate layers, and this is the diagram I'd draw in an interview.

**Object level** — can you see this object at all. That's a permission set. I cloned no
profiles; everything is permission sets on top of a minimum-access profile, which is the
modern practice.

**Field level** — you can see the machine, but can you see `Sale_Value__c`? A service engineer
can't. They need to fix the machine; they don't need to know what the customer paid.

**Record level** — org-wide defaults are Private on anything with money or commercial terms on
it, and sharing rules open it back up selectively. Engineers get machines in their region.

**And then code.** This is the layer people forget. Apex runs in system mode by default, which
means a SOQL query ignores all three layers above. So my queries use `WITH USER_MODE`, and I
wrote four tests using `System.runAs` that log in as an engineer and assert they *can't* read
an AMC contract.

Writing those tests found a real mistake: my sales executive couldn't read the annual fee on a
contract — the exact number they price the renewal from. That was an oversight, and the test
is what surfaced it."

**IF ASKED** — *"What's the difference between profile and permission set?"* → "A profile is
one per user and is the baseline. Permission sets stack on top, so you grant extra access
without cloning a profile for every combination."

---

## Slide 8 — Apex: the structure (6:45–7:30)

**SHOW**
> **20 Apex classes · 15 test classes · 89 tests · 100% pass · 96% coverage**
>
> ```
> CaseTrigger  (1 line)
>      ↓
> CaseTriggerHandler  — decides WHICH records matter
>      ↓
> MachineFailureService  — does the work
>      ↑
> MaintenanceBatch  — calls the same service nightly
> ```
>
> **Bulkified** · 200-record test passes · no SOQL in loops

**SAY**

"My Apex is in three layers: trigger, handler, service.

The trigger is one line. The handler works out which records are interesting — for example,
which of these new cases are breakdowns with a machine attached — and hands that set to a
service. The service does the work and doesn't know or care that a trigger called it. Which is
why the nightly batch can call the same method.

Everything is **bulkified** — no SOQL inside a loop, no DML inside a loop. I have a test that
prices two hundred machines in a single transaction and asserts it stays inside governor
limits, because 'it works for one record' is not the same as 'it works'.

**Eighty-nine tests, all passing, 96% coverage** against a required 85%. And the coverage
number is the least interesting part — the tests that matter are the ones asserting *behaviour*,
not the ones inflating a percentage."

**IF ASKED** — *"What are governor limits?"* → "Salesforce is multi-tenant — one database
serves every customer. So each transaction gets a fixed ration: 100 SOQL queries, 150 DML
statements. The limits stop one tenant starving another."

---

## Slide 9 — LWC and the user interface (7:30–8:15)

**SHOW**
> **6 Lightning Web Components**
>
> | Component | What it does |
> |---|---|
> | Machine Health | Live score, colour-coded, simulate a reading |
> | Machine Timeline | Every event on one machine, in order |
> | Engineer Assignment | Ranks engineers by skill + availability |
> | Spare Parts | Stock with a low-stock filter |
> | Machine Scanner | Search/scan from the utility bar |
> | Machine QR Code | Puts a scannable code on the machine |
>
> **Dynamic Forms · custom app · utility bar**

**SAY**

"Six Lightning Web Components. The one I'd demo is **Machine Timeline** — it pulls service
visits, cases, readings and contract events for one machine and shows them as a single ordered
history. That's the question the whole system exists to answer: what has happened to this
machine?

**Engineer Assignment** is the one with real logic behind it — it scores every engineer on
skill match and current workload and ranks them, so a dispatcher sees who to send and *why*.

The controllers behind these are deliberately thin. They take arguments, call a service,
return a wrapper. No business rules in a controller — because if a rule lives in a controller,
the batch job can't reuse it."

**IF ASKED** — *"Why LWC and not Aura?"* → "LWC is the current standard — it's built on web
standards, it's lighter, and it's what Salesforce recommends for new work."

---

## Slide 10 — Reports and dashboards (8:15–8:50)

**SHOW**
> **17 reports · 2 dashboards**
>
> - **Matrix** — region down, priority across
> - **Joined** — cases, visits and contracts side by side
> - **Cross filter** — machines with *no* AMC contract (10 of 20)
> - **Dynamic dashboard** — runs as whoever opens it

**SAY**

"Seventeen reports. Three types worth naming.

A **matrix report** — region down the side, case priority across the top. One glance tells you
whether a region generates emergencies or routine work.

A **joined report** — three blocks sharing the machine: its cases, its visits, its contracts.

And a **cross filter**, which answers a question a normal filter can't: *which machines have no
contract at all?* You can't filter on the absence of a related record — there's no field for
it. That report returns ten of my twenty machines, and I checked it against a SOQL count to be
sure. Those ten are the renewal pipeline nobody has called.

The dashboards are **dynamic** — they run as whoever opens them, so each person sees their own
data through their own sharing rules, not a snapshot of someone else's view."

**IF ASKED** — *"Dynamic vs static dashboard?"* → "A static one runs as one fixed user, so
everyone sees that person's data. A dynamic one runs as the viewer."

---

## Slide 11 — What went wrong (8:50–9:30)

**SHOW**
> **Deploying a component is not the same as exercising it.**
>
> | Found | How |
> |---|---|
> | Approval process could never fire | Opened the record and looked |
> | 4 of 7 SLA breaches were false | Asked whether record types were needed |
> | Report returned 0 rows, no error | Compared against SOQL |
> | Cross filter silently dropped on deploy | Read it back from the org |
>
> **Every one deployed "successfully".**

**SAY**

"I want to spend thirty seconds on what went wrong, because it's the part I actually learned
from.

Four real defects. An approval process that could never fire. Four false SLA breaches. A report
that returned zero rows. A cross filter that deployed successfully and was then silently thrown
away by the platform.

**Every single one of those deployed without an error.** Not one was found by a test. They were
found by opening the thing a user would open and looking at it, and by reading every number
back out of the org instead of trusting what I thought I'd built.

That's the sentence I'd take into a developer job: *deploying a component is not the same as
exercising it.*"

**IF ASKED** — *"Why didn't tests catch them?"* → "Tests assert the code I wrote. Three of
those four were configuration, and the fourth was the platform ignoring my metadata. Tests
can't see any of that."

---

## Slide 12 — What I'd do next (9:30–9:50)

**SHOW**
> **Honest about what isn't here**
>
> - No callouts or Platform Events — nothing in scope needed them
> - No account teams — every rule here is categorical, so sharing rules cover it
> - Not run in a second org
>
> **Next:** archive old readings in the batch · an integration when there's something to integrate

**SAY**

"And what isn't in it. There are no callouts, no Platform Events, no Queueable — because
nothing in scope needed them, and adding one to prove I can would be a mechanism with no rule
behind it.

The documentation has a section that lists every gap like that with the reason. I'd rather
state it than have someone find it.

If I kept going: machine readings are the table that grows without bound, so the nightly batch
should archive old ones. And an integration — once there's an actual system to integrate with."

**IF ASKED** — *"When would you use Platform Events?"* → "When two processes need to be
decoupled — something publishes an event and doesn't care who's listening. Nothing here has
two sides like that."

---

## Slide 13 — Close (9:50–10:00)

**SHOW**
> # EquipCare 360
> **17 objects + 1 custom metadata type · 11 Flows · 20 Apex classes · 6 LWCs · 89 tests · 96% coverage**
>
> *One machine. Its whole life. In one place.*
>
> **Questions?**

**SAY**

"That's EquipCare 360. Seventeen objects, eleven Flows, twenty Apex classes, six components,
eighty-nine tests at 96% coverage — and four real defects found and fixed along the way.

The one-line version: one machine, its whole life, in one place.

Happy to take questions."

---

## Appendix — the five questions most likely to come

**1. "Walk me through what happens when a breakdown comes in."**
> Call handler opens the machine, clicks *Log a Breakdown*, picks the symptom and severity.
> The flow derives priority from severity and creates the case. A before-save flow stamps the
> account and model; an after-save flow routes it to the Unassigned queue. The trigger fires
> `MachineFailureService`, which checks whether this is the third breakdown in 90 days — if it
> is, it flags the machine and raises a Quality Review. And a scheduled path starts a
> four-hour SLA clock.

**2. "What's the order of execution?"**
> Short version: validation rules, then before triggers, then the record saves, then after
> triggers, then roll-ups and workflow, then after-save flows. I don't have it memorised
> perfectly, but the part that matters in practice is that before-save Flow runs *before*
> before-triggers, which is why I put field stamping in Flow and record-selection logic in the
> trigger.

**3. "How do you avoid hitting governor limits?"**
> Bulkify everything — collect ids in a loop, query once outside it, DML once at the end.
> Never SOQL or DML inside a loop. For large volumes, use Batch Apex, which gives each chunk
> of 200 fresh limits.

**4. "What's the difference between `with sharing` and `without sharing`?"**
> `with sharing` makes Apex respect the running user's record access. `without sharing`
> ignores it. Everything in my project is `with sharing` except one small class, `SystemAccess`,
> which exists so the two places that genuinely need to write a record the user can't see are
> in one obvious, auditable place.

**5. "If you had to add one thing right now, what?"**
> Archiving for machine readings. It's the only table that grows without a ceiling, and the
> nightly batch is already running — it's the natural place to put it.

---

## Practice notes

- **Rehearse twice with a timer.** Slides 3, 5 and 7 are where you'll overrun; everything else
  is quick. If you're over at slide 7, cut the LWC detail on slide 9 to two sentences.
- **Slide 6 and slide 11 are your strongest material.** They're the only parts that show
  judgement rather than feature coverage. Don't rush them to protect the feature slides.
- **Have the org open** on the Machine Timeline and the Executive Dashboard, in case someone
  asks to see it.
- **If you blank:** every slide answers "what did you build, and why that choice". Say what,
  then say why. That'll get you moving again.
