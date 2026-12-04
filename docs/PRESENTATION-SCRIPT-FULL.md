# EquipCare 360 - presentation script
Companion to `EquipCare-360-Presentation.pptx`. Every block below is also in that slide's PowerPoint notes pane, so you can present from Presenter View alone.
Total runtime about 14 minutes. If you are held to 10, cut slides 07, 09, 11 and 13 - they are evidence slides and the deck still argues without them.

---

## Slide 01 - Title

```
TIMING 0:00-0:40

"Good morning. I'm [name], and I built EquipCare 360 - a Salesforce CRM for industrial
equipment manufacturers.

The thing that makes this domain interesting is that the sale is the small part. A compressor
or a CNC machine sells once. It then runs on a customer's factory floor for ten years, and in
those ten years it gets serviced, it breaks down, it consumes spare parts, and it carries a
maintenance contract that has to be renewed. All of the money, and all of the risk, is after
the sale.

So this system is not about selling machines. It is about keeping them alive, and knowing what
each one has cost you.

I'll take you through the business problem, the data model, the automation, the security
model, and then the four real defects I found and fixed. Everything you'll see is screenshots
from my own org - nothing here is a mock-up."

DELIVERY: don't read the five numbers at the bottom. They're there so the evaluator can see
the scale while you talk.
```

---

## Slide 02 - The problem

```
TIMING 0:40-1:50

"Here is the problem, and I want to ground it in what the industry actually reports rather
than in a story I made up.

First - downtime is the cost that dwarfs everything else. Siemens' 2024 downtime study puts
unscheduled downtime at around eleven percent of annual revenue across the world's five hundred
largest companies. MaintainX's 2024 maintenance survey puts an average hour of unplanned
downtime near twenty-five thousand dollars. The exact figure varies enormously by sector, and
these are vendor studies, so I'd treat them as directional - but the order of magnitude is not
in dispute.

Second - manufacturers cannot see their own installed base. Research summarised from Bain puts
realised service revenue from the installed base at only ten to twenty-five percent of its
potential. Not because the work isn't wanted, but because nobody knows what is installed where.

Third - the service history is scattered. Breakdowns in email, visits on paper, contracts in a
spreadsheet, parts counted by hand.

And fourth, which follows from the others - the renewal is missed rather than lost. Infosys
BPM make this point well: when an OEM cannot say what is installed where, the customer calls
whoever answers first. The contract isn't competed away. It's forgotten.

Those four are the problem EquipCare 360 is built against."

IF ASKED "are those figures audited?" - "No. They're vendor and consulting studies and I've
labelled them as such on the slide. I'm using them for order of magnitude, not precision."
```

---

## Slide 03 - Who actually has this problem

```
TIMING 1:50-2:45

"I want to be specific about who has this problem, because 'manufacturing' is too broad to
design for.

Six sectors share one operating pattern. Industrial air compressors - continuous duty, so an
hour down stops the plant. CNC machine tools - high value and precision, where degradation
shows up in the output before it shows up as a fault. Pumps and motors - thousands of low-value
units spread thin across sites, where visibility IS the whole problem. Diesel gensets - standby
assets that must work the one day a year they're needed. Packaging machinery - line-integrated,
so one failure idles everything downstream. And medical imaging - contract-heavy and regulated,
where every service event has to be evidenced.

The pattern they share is four things. One asset with a long life, so the record that matters
is the machine and not the order. Many child events hanging off it - readings, visits, parts,
cases, contracts. Money and safety data mixed together, so not everyone may see everything.
And reactive by default - without a system you find out when the customer phones.

I modelled EquipCare 360 on that pattern, not on a single company. That's deliberate: a model
built for one customer's quirks doesn't survive the second customer."
```

---

## Slide 04 - The answer

```
TIMING 2:45-3:30

"So here's the answer, in six parts.

Model it once - seventeen objects with the installed machine at the centre, and every
relationship type chosen because of what it means, not because it was convenient.

Automate declaratively - eleven Flows, which an administrator can retune without a developer.

Compute in Apex - twenty classes for the things Flow genuinely can't do: health scoring across
readings, AMC pricing, repeat-failure detection.

Surface it - six Lightning Web Components that put one machine's whole history on one screen.

Secure it - four layers, object, field, record and code, each one tested.

Measure it - seventeen reports and two dynamic dashboards that read back what actually
happened, rather than what I believed I'd built.

The middle of that diagram is the one sentence I'd want remembered: one machine, its whole
life, in one place."

DELIVERY: this is the slide to pause on. Go round the wheel in order, one sentence each.
```

---

## Slide 05 - How I built it

```
TIMING 3:30-4:10

"Briefly, how I actually built it - five passes over the same org.

Model, configure, automate, secure, prove.

The rule I held to was that each pass only began once the one before it could be DEMONSTRATED
in the org. Not once it had deployed without an error - because, as I'll show you at the end,
four separate things in this project deployed perfectly and were still wrong.

And one rule governed all five: declarative first. Apex only where Flow genuinely cannot reach.
The reason isn't purity, it's maintenance - if the business wants the SLA changed from four
hours to three, an admin should open Flow Builder and change a number. That shouldn't need me."
```

---

## Slide 06 - Data model

```
TIMING 4:10-5:10  [LONGEST SLIDE - take your time]

"The data model. Seventeen objects, twelve of them custom. But the object count isn't the
design decision - the RELATIONSHIP TYPES are.

Machine Reading and Service Visit are Master-Detail to the machine. A sensor reading has no
meaning on its own; delete the machine and the readings should go with it. Master-Detail also
gives me roll-up summary fields, so the machine's total running cost maintains itself with no
Apex at all.

AMC Contract and Case are Lookups, not Master-Details. A contract is a commercial document with
its own life. It survives the machine being re-pointed, and legally you don't delete a signed
contract because the asset went.

If I had to give that distinction in one line: Master-Detail when the child is meaningless
alone, Lookup when it has independent value.

And Service Part Usage is a junction object - two Master-Details, one to the visit and one to
the part. It also stores the cost AT THE TIME the part was fitted, rather than looking up
today's price. That matters: if I'd used a lookup, last year's profit figures would silently
change every time a price was updated."

IF ASKED "why not a formula for the cost?" - "Because a formula recalculates. Historic cost has
to be frozen."
IF ASKED "how many Master-Details per object?" - "Two. Which is exactly why a junction object
works - it spends both."
```

---

## Slide 07 - The objects in the org

```
TIMING 5:10-5:45

"These are the objects in the org - not a diagram, the actual setup pages.

Twelve custom objects on the left. The two worth pointing at are the middle and the right.

The middle one proves the junction: Service Part Usage carries two Master-Detail fields, one to
Service Visit and one to Spare Part. That's what makes it a genuine many-to-many junction
rather than just an object with two lookups on it.

The right one is custom metadata. The health-score thresholds - what counts as a normal
temperature or vibration for each machine type - live in Machine_Threshold__mdt, not hard-coded
in Apex. So an administrator can retune the scoring for a new machine type without a
deployment, and the thresholds move between orgs with the metadata rather than as data."

IF ASKED "custom metadata vs custom settings?" - "Custom metadata deploys with the org and is
queryable in Apex without counting against SOQL limits. Custom settings are closer to data."
```

---

## Slide 08 - Fields and validation

```
TIMING 5:45-6:25

"The field layer, and one rule: derive it, don't store it.

If a formula or a roll-up can produce the value, never give a user a field to type it into.
Derived data cannot drift out of step with the data it came from.

Region is a formula field reading through to the account's state - so it can never disagree
with the account. One useful side effect: a report can GROUP BY a formula field even though
SOQL cannot, and my regional demand report does exactly that.

Total Parts Cost is a roll-up summary, so the machine's running cost maintains itself with zero
Apex. Profit is a formula - sale value minus labour minus parts. Warranty Status is computed
from a date, so it's correct on the morning it expires without anything having to run.

And eight validation rules stop bad data at the door. The bottom-left screenshot is one firing:
a machine code that isn't EQ followed by four digits is simply refused on save."

IF ASKED "formula vs roll-up?" - "Formula works across fields on one record or up to a parent.
Roll-up aggregates down from children and requires Master-Detail."
```

---

## Slide 09 - The record page

```
TIMING 6:25-6:55

"This is the page a user actually opens.

I used Dynamic Forms rather than a classic page layout, so fields are grouped into meaningful
sections and shown conditionally. The financial section is a section, which means it can be
hidden from the people who shouldn't see it - that ties directly into the security model in a
few slides.

The related lists give the machine's child history in place - its visits, its readings, its
cases, its contracts.

And the last one is a list view I use constantly in the demo: machines currently at risk,
filtered on the health score the nightly batch writes."
```

---

## Slide 10 - Flows

```
TIMING 6:55-7:50

"Automation. Eleven Flows, and I want to show they're four genuinely different kinds, not
eleven of the same thing.

Seven record-triggered - stamping fields before save, routing a case to the Unassigned queue,
adjusting stock when a part is fitted, deriving the part cost.

Two scheduled - raising an AMC renewal and a warranty renewal ninety days before expiry. That's
the one that directly attacks the 'renewal is forgotten' problem from slide two.

One screen flow - Log a Breakdown, which is the call handler's front door.

And one subflow - a shared fault handler, so every Flow logs its errors the same way instead of
each one reinventing it.

The screen flow is the design decision I'd defend hardest. The person on the phone knows the
machine has stopped. They do NOT know whether that's a High or a Medium priority. So the flow
asks them what they know - the symptom and how bad it is - and computes the priority they
don't. You should never ask a user for a value they're not qualified to give."

IF ASKED "before-save flow or before-trigger?" - "Before-save Flow runs before before-triggers
and is faster, so field stamping is in Flow and record-selection logic is in the trigger."
```

---

## Slide 11 - Approvals

```
TIMING 7:50-8:20

"One approval process, and I'm showing it as a sequence because an approval that's only been
configured isn't evidence - an approval that's been RUN is.

Left to right: the rule, with its entry criteria and the submitter's manager as approver. Then
a quote with a twelve percent discount submitted, moving from Draft to Needs Review. Then the
manager approving it. Then the approval history, which records who approved it and when.

The business point is that a discount beyond the threshold can't be given quietly. The control
isn't a policy document - it's structural, and it leaves an audit trail.

This is also one of the four defects I'll come to: the first version of this approval process
could never fire, because its entry criteria couldn't be met by any record the system actually
created. It deployed perfectly."
```

---

## Slide 12 - Apex architecture

```
TIMING 8:20-9:05

"The Apex. Three layers: trigger, handler, service.

The trigger is literally one line - it news up a handler and calls run. There are three
triggers, one per object. The reason is order of execution: Salesforce gives no guarantee about
which of two triggers on the same object runs first, so having exactly one means never needing
that guarantee.

The handler decides WHICH records are interesting - for instance, which of these new cases are
breakdowns with a machine attached - and hands that set to a service.

The service does the work, and critically it does not know a trigger called it. Which is why
the nightly batch can call the same method. The nightly run is not a second implementation of
anything.

Two safeguards sit in the base class. A recursion guard, so a handler that updates its own
record can't re-enter itself. And a bypass - settable in code or by custom permission - so a
bulk data load doesn't re-run automation over rows that are already correct.

And one deliberate exception to 'with sharing': a small class called SystemAccess. It exists so
that the two places that genuinely must write a record the running user can't see are in one
small, obvious, auditable class - rather than marking a service 'without sharing' and forgetting
why."

IF ASKED "what are governor limits?" - "Salesforce is multi-tenant; one database serves every
customer. Each transaction gets a fixed ration - 100 SOQL, 150 DML. They stop one tenant
starving another."
```

---

## Slide 13 - Apex proven

```
TIMING 9:05-9:40

"And this is that Apex having actually run - not unit tests, the batch against real data
overnight.

The batch completes cleanly in Apex Jobs. AMCPricingService has priced the renewal opportunity
for machine EQ-1001 at sixty thousand. MachineHealthService has dropped EQ-1009 to Critical
based on its sensor readings against the custom-metadata thresholds. And MachineFailureService
has seen a third failure in ninety days on EQ-1007 and raised a Quality Review case for it.

That last one is the repeat-failure rule, and it's the one with real business value: a machine
that keeps failing isn't a maintenance problem, it's a quality problem, and it needs
investigating rather than repairing again."
```

---

## Slide 14 - Lightning Web Components

```
TIMING 9:40-10:20

"Six Lightning Web Components. Every one of them is the same question asked by a different
person.

Machine Timeline is the one I'd demo. It pulls service visits, cases, readings and contract
events for one machine and shows them as a single ordered history. That's the question the
whole system exists to answer - and notice it only works because of the relationships on the
data model slide.

Machine Health shows the live score, and the second screenshot is the same component after I
simulate an abnormal reading - the score falls and the component recolours. That's my demo
button.

Engineer Assignment is the one with real logic behind it: it scores every engineer on skill
match and current workload and ranks them, so a dispatcher sees who to send and WHY.

Spare Parts with its low-stock filter is the storekeeper's view, reading the same inventory the
Flows adjust. And the scanner sits in the utility bar so a machine can be opened from anywhere
in the app.

The controllers behind these are deliberately thin - take arguments, call a service, return a
wrapper. No business rule in a controller, because if a rule lived there the batch job couldn't
reuse it."
```

---

## Slide 15 - Security model

```
TIMING 10:20-11:10

"Security, in four layers, narrowing down. This is the diagram I'd draw in an interview.

Object level - can you see this object at all. Seven permission sets on a minimum-access
profile. I cloned no profiles, which is the modern practice, because permission sets stack and
profiles don't.

Field level - you can see the machine, but can you see Sale_Value__c? A service engineer
cannot. They need to fix the machine; they don't need to know what the customer paid for it.

Record level - org-wide defaults are Private on anything with money or commercial terms on it,
and three sharing rules open it back up selectively. Engineers get the machines in their region.

And then code. This is the layer people forget. Apex runs in system mode by default, so a plain
SOQL query ignores all three layers above it. My queries use WITH USER_MODE.

The six screenshots on the right are me logged in as each persona, proving it. Engineer -
financials hidden, no AMC access. Service manager - still no AMC. Sales - reads the contract.
Inventory - no machine access. Executive - read, never edit.

And writing those tests found a real mistake, which is the box at the bottom left. My sales
executive could NOT read the annual fee on a contract - the exact number they price a renewal
from. That's an over-restriction, and it was surfaced by a negative assertion, not by a user
complaining."

IF ASKED "profile vs permission set?" - "A profile is one per user and is the baseline.
Permission sets stack on top, so you grant extra access without cloning a profile for every
combination."
```

---

## Slide 16 - Reports and dashboards

```
TIMING 11:10-11:50

"Seventeen reports, two dashboards. Four worth naming.

The executive dashboard is dynamic - it runs as whoever opens it, so each person sees their own
data through their own sharing rules, rather than a snapshot of one fixed user's view.

A matrix report - region down the side, priority across the top. One glance says whether a
region generates emergencies or routine work.

A joined report - cases and visits side by side on the same machine, which no single report
type spans.

And the cross filter, which is the one I'd defend as the most commercially valuable thing in
the deck. It answers a question a normal filter cannot: which machines have NO contract at all?
You can't filter on the absence of a related record - there's no field for it.

It returns ten of my twenty machines. I checked that against a SOQL count rather than trusting
it. Those ten are a renewal pipeline nobody has called - that is the whole system justifying
itself in a single report."

IF ASKED "dynamic vs static dashboard?" - "Static runs as one fixed user so everyone sees that
person's data. Dynamic runs as the viewer. The trade-off is dynamic ones can't be scheduled."
```

---

## Slide 17 - Testing

```
TIMING 11:50-12:20

"Eighty-nine tests, all passing, ninety-six percent coverage against a required eighty-five.

But I'd argue the percentage is the least interesting number on this slide, because coverage
only tells you which lines ran - not whether they did the right thing.

The four kinds on the right are what I'd actually point at. Behaviour tests asserting what the
code should DO. Bulk tests - two hundred records in one transaction, asserting it stays inside
governor limits, because 'it works for one record' is not the same as 'it works'. Negative
security tests, using System.runAs to assert what a persona CANNOT read - and a positive-only
suite can never catch an over-grant. And regression tests, one of which exists purely because I
got something wrong: the platform fills RecordTypeId with the running user's default BEFORE a
before-insert trigger runs, so the obvious guard stamps nothing."
```

---

## Slide 18 - What went wrong

```
TIMING 12:20-13:00  [THE STRONGEST SLIDE - do not rush it]

"I want to spend a minute on what went wrong, because it's the part I actually learned from.

Four real defects. An approval process that could never fire - its entry criteria couldn't be
met by anything the system created. Four of seven SLA breaches that were false, because the
escalation flow was firing on every case with a machine, including preventive work the batch
raised at two in the morning. A report returning zero rows because of a default time-frame
filter the platform added and never mentioned. And a cross filter that deployed successfully
and was then silently thrown away - it returned twenty rows instead of ten.

Every single one of those deployed without an error. Not one was found by a test. Three were
configuration, and the fourth was the platform ignoring my metadata - and tests can't see
either of those.

They were found by opening the thing a user would open and looking at it, and by reading every
number back out of the org instead of trusting what I thought I'd built.

That's the sentence I'd take into a developer job: deploying a component is not the same as
exercising it."
```

---

## Slide 19 - Impact

```
TIMING 13:00-13:35

"Tying it back to the sectors from slide three - what does this actually change.

Reductions: unplanned downtime, because a falling health score raises the case before the
machine stops. Mean time to repair, because the engineer arrives knowing the history and
carrying the right part. Wrong-engineer dispatches, because assignment is ranked on skill and
workload rather than on who answered. Stock-outs discovered mid-repair. And silent contract
lapses, because a renewal is raised ninety days out automatically.

Improvements: visibility of the installed base. Contract attach rate - the uncovered-machine
report is a call list rather than a mystery. First-time fix rate, because repeat failures get
investigated instead of re-patched. Cost truth per machine. And auditability, because field
history, approval history and SLA evidence are all retained.

I want to be straight about one thing, which is the line at the bottom. These are the effects
the build is DESIGNED to produce, in a twenty-machine Developer Edition org. They are not
measured outcomes at a customer, and I wouldn't present them as if they were."

DELIVERY: the honesty line at the bottom is worth saying out loud. Evaluators notice it.
```

---

## Slide 20 - Close

```
TIMING 13:35-14:00

"That's EquipCare 360.

Seventeen objects, eleven Flows, twenty Apex classes, six components, seventeen reports,
eighty-nine tests at ninety-six percent coverage - and four real defects found and fixed along
the way.

Built declaratively first, coded only where that couldn't reach, secured in four layers, and
checked by opening it rather than by trusting the deploy log.

The one-line version: one machine, its whole life, in one place.

Happy to take questions."

THE FIVE QUESTIONS MOST LIKELY TO COME:

1. "Walk me through a breakdown coming in." - Call handler opens the machine, clicks Log a
   Breakdown, picks symptom and severity. The flow derives priority and creates the case. A
   before-save flow stamps account and model; an after-save flow routes it to the Unassigned
   queue. The trigger fires MachineFailureService, which checks for a third breakdown in 90
   days and raises a Quality Review if so. A scheduled path starts the four-hour SLA clock.

2. "What's the order of execution?" - Validation rules, before triggers, the save, after
   triggers, roll-ups and workflow, then after-save flows. The part that matters in practice:
   before-save Flow runs before before-triggers, which is why field stamping is in Flow and
   record-selection logic is in the trigger.

3. "How do you avoid governor limits?" - Collect ids in the loop, query once outside it, DML
   once at the end. Never SOQL or DML in a loop. For volume, Batch Apex gives each chunk of 200
   fresh limits.

4. "with sharing vs without sharing?" - with sharing respects the running user's record access.
   Everything here is with sharing except SystemAccess, which exists so the two places that
   must write a record the user can't see are in one auditable class.

5. "If you had to add one thing right now?" - Archiving for machine readings. It's the only
   table growing without a ceiling, and the nightly batch is already running.

IF YOU BLANK: every slide answers "what did you build, and why that choice". Say what, then say
why.
```
