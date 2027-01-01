---
layout: post
title: The Code Base Nobody Designed
subtitle: "How to hold coding agents to your idea of good"
category: "AI"
ref: codebasenobodydesigned
description: "A pattern for agentic coding that holds the agent to your idea of good: teach, check and judge, one unit per discipline"
lang: en
fb-img: /assets/posts/unplanned-house/share.jpg
fb-img-alt: "A small house with many extensions that don't fit together, next to the title The Code Base Nobody Designed"
twitter-card: summary_large_image
bigimg: /assets/posts/unplanned-house/header.webp
header-class: header-house
---

For three decades I wrote my code myself, following practices like TDD and Clean Code. In 2026 I switched to agentic coding: I describe the behaviour and the technical constraints, and the agent writes the code.

The first iterations were incredibly fast. But after a while I always ended up in a place I knew from earlier projects, the ones where I had to work with legacy systems:

- The code was hard to reason about.
- Every change caused more side effects.
- More and more edge cases behaved in surprising ways.

I wanted to find out why this happens and how to stop it. You may know the building blocks of an agent harness: instructions, hooks, subagents. This post shows how I combine them into one pattern that holds the agent to my idea of good, one unit per discipline. It's the approach that has worked for me so far, and I'm sharing it to learn what others have found.

<!--more-->

> Working out loud
> {: .callout-title}
>
> This post is a snapshot of work in progress. The field is young and I'm still learning, so I'm sharing the pattern before it's finished. I'll keep refining it as I learn, from my own work and from your feedback. If you've tried something similar, found a pattern of your own, or see where this one breaks, write to me at [feedback@agiledojo.de](mailto:feedback@agiledojo.de).
>
> *Last updated: 31 December 2026*
{: .callout .callout-info}

{::options toc_levels="2" /}

<details class="toc" markdown="1">
<summary>In this post</summary>

* TOC
{:toc}

</details>

## Agents make code bases worse over time

It was a comfort to find out that I wasn't the only one. Kent Beck, whose XP practices shaped how I wrote code for most of my career, [describes the same thing](https://newsletter.kentbeck.com/p/augmented-coding-and-design) with his "genie", as he calls the agent: *"One of the not-so-magical things about today's genies is their lack of taste. That giant function? I just added another 20 lines to it. That direct field access? I just used it 20 more times. The genie seems to assume that its planetary-sized brain is capable of handling any amount of complexity, so it needn't ever reduce complexity. It's right until it isn't."* With every feature the complexity grows, until nobody can handle it anymore, not even the genie.

## Untuned, inconsistent defaults pile up into entropy

So why does it happen? Here is my hypothesis. In my prompts I specify the behaviour, the technical constraints and the solution design of the feature at hand. What no prompt carries is the engineering knowledge that applies to every feature, whatever the product does: the principles and practices that make a solution good, in disciplines such as architecture, clean code or documentation. So the agent fills the gap with plausible defaults, and two things go wrong with them:

- **They aren't tuned for good design.** Dex Horthy, the author of *12-Factor Agents*, [explains why](https://github.com/humanlayer/advanced-context-engineering-for-coding-agents/blob/main/wsff.md): coding models are trained with rewards, and the reward is whether the tests pass. *"If the tests pass, we win, but there is no penalty for eroding codebase maintainability."* Good design has no fast test, so it hardly shapes how the models write code.
- **They aren't consistent.** Each session picks slightly different defaults, because language models are nondeterministic, and each session sees only part of the code base. Even when every default is a good practice, nobody has decided which one applies. Development is iterative, so every session builds on what the previous ones left behind, and the inconsistencies pile up.

The defaults add up to an accidental design, grown one session at a time, just like the legacy systems I knew. Its quality is accidental too: whether the system is maintainable, fast or accessible depends on each session's defaults. The old name for this is software entropy: each inconsistent default adds disorder, and the disorder shows up as complexity the problem doesn't need. Back in the 1970s, Manny Lehman observed that a system that keeps changing gets more complex unless someone does the work to keep it simple.

<div class="callout callout-example" markdown="1">

An illustrative example: three sessions, three good practices
{: .callout-title}

Imagine a web app for teams. You ask the agent for three features, each in its own session: signing up, changing your email address in the preferences, and inviting colleagues. Your specification says exactly what a valid email address is. It doesn't say where that check belongs in the code. So every session follows a good practice of its own:

{% include diagram.html name="email-sessions" alt="Three snapshots of the code base. Session 1, sign-up, checks input as early as possible and puts the email check into the sign-up form. Session 2, preferences, puts business rules into the domain layer and adds an Email type with the same check, which the User entity uses. Session 3, invitations, reuses what already exists, but it takes the check from the sign-up form, so the invitation page now depends on that form." %}

Each decision is reasonable, and every test is green. Session 2 even found a good home for the rule, the `Email` type, but session 3 didn't know that and picked the other copy. Together, they make a design nobody would choose. If the rule changes, someone has to find both copies. And whoever changes the sign-up form can now break the invitations.

A better specification wouldn't have prevented this, because the behaviour was specified correctly. What was missing was a design principle that says where such a rule lives.

And that was one rule. Multiply it by every session, and you get a code base nobody designed.

</div>

## A harness works against entropy

Over the last four months I built a harness against this entropy in my side project `estimate`, a web app in which dev teams estimate backlog items together with three-point estimates. It starts with a Definition of Good, the reference point that every change is measured against, and adds three layers on top: teach, check and judge. I'll walk through them one by one. The order is logical; the real history was messier.

Birgitta Böckeler gives a good overview of the building blocks in [Harness engineering for coding agent users](https://martinfowler.com/articles/harness-engineering.html): guides that steer the agent before it acts, and sensors that check the result afterwards, either with scripts or with a model. My three layers fit into that picture. What I add is how to bundle them: one unit per discipline, built around one Definition of Good.

## A Definition of Good sets the reference point

Neither a feature request nor a product specification carries this engineering knowledge, so it needs a place of its own. For decades that place was my head, and I applied the knowledge while I was typing. Now the agent does the typing, and it can't read my mind. So I had to do two things:

- **Write "good" down.** The agent needs a clear structure that it can follow.
- **Split it by discipline.** Architecture, clean code and documentation, for example, are different **disciplines**, each with its own principles and practices. The agent rarely needs all of them at once, and the more rules it has to juggle, the worse it follows each one. Split up, it gets only the rules that matter for the work at hand.

The result is a **Definition of Good**: one file per discipline that says what "good" means there. The name borrows from the Definition of Done in Scrum, which sets the minimum for calling work finished.

It's the reference point that was missing. Without it, nobody can tell disorder from a deliberate choice. With it, every deviation is drift that the harness can detect and correct.

A Definition of Good is a list of rules, and three things make them work. Each one answers a problem I ran into:

- **Named rules.** Feedback like "this code is in the wrong place" starts a discussion. Feedback like "violates `ui-no-adapters`" doesn't. A name makes a violation precise, and it lets the agent and me talk about the same rule without restating it.
- **A short why.** The agent follows rules literally. When a case comes up that the rule doesn't cover, it either breaks the rule or applies it where it makes no sense. If it knows *why* the rule exists, it can decide in the spirit of the rule. The why also points back to the quality goal the rule serves.
- **Examples of good and bad.** An abstract rule gets interpreted differently in each session, which is the same nondeterminism that lets the disorder grow in the first place. An example pins the interpretation down.

Here's what one rule looks like, using the email check from above:

> An extract from a Definition of Good for clean code
> {: .callout-title}
>
> `self-validating-types`
> {: .callout-heading}
>
> **Rule:** A value with a constraint, such as a format or a range, is created only through a factory that checks the constraint. All other code takes the type, not the raw value, and never checks it again.
>
> **Why:** When every place checks a value on its own, the checks drift apart. When the constraint lives in one type, it changes in one place, and the compiler points to every place that still passes a raw string.
>
> **Good:** the type checks the address, once.
>
> ```ts
> class Email {
>   private constructor(private readonly address: string) {}
>
>   static parse(input: string): Email {
>     if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(input)) {
>       throw new Error('invalid email')
>     }
>     return new Email(input)
>   }
>
>   toString() { return this.address }
> }
>
> function invite(email: Email) {
>   // send the invitation
> }
> ```
>
> **Bad:** every function that takes an address has to check it.
>
> ```ts
> function invite(email: string) {
>   if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
>     throw new Error('invalid email')
>   }
>   // send the invitation
> }
> ```
{: .callout .callout-example}

Such a type also settles the argument between the first two sessions of the example: the form can check early by creating an `Email`, while the rule itself lives in the domain.

## Teach: instructions that arrive just in time

A Definition of Good on its own changes nothing: a file the agent never reads can't hold it to anything. The harness has to bring the rules into the work, and no single mechanism can do that for all of them. Some rules have to be known before the agent writes, some a script can check, and some need judgment. That's why the harness has layers, each answering a limit of the one before. The obvious first one: tell the agent what good looks like. But rules pasted into a prompt or a project-wide instruction file run into three problems:

- **Rules get lost in a long session.** Models [pay most attention to the beginning and the end of their context, and less to the middle](https://arxiv.org/abs/2307.03172). Rules loaded at the start of a session soon end up in the middle.
- **Too many rules at once dilute each other.** The more instructions a model has to follow at the same time, [the worse it follows each one](https://arxiv.org/abs/2507.11538). A project-wide file holds the rules of every discipline, even when only one of them matters.
- **Rules don't say when to apply them.** The Definition of Good says what good is, but not what to check at which moment.

In my setup, Agent Skills solve these problems. Agent Skills are an open format for agent instructions, and two of their features matter here:

- **A trigger in the front matter.** The skill's `description` tells the agent when to load it, for example "Use before writing or changing source code". The agent loads the skill by itself when the task matches: just in time, right before the decision, when the rules sit at the end of the context.
- **Progressive disclosure.** The agent gets information in stages, only as much as the current step needs. The name and description are always in the context; the body loads when the trigger fires; files the body refers to, such as the Definition of Good, load only when the agent follows the reference. And since each skill covers one discipline, only the rules for the current work are loaded. For example, while the agent works on docs, the architecture rules don't compete for its attention.

Here is a simplified version of my clean-code skill for writing code:

```markdown
---
name: writing
description: Clean-code checklist for writing source code. Use before writing or changing source code, including tests.   ①
---

# Writing clean code

Read the Definition of Good in `references/definition-of-good.md`;   ②
it holds the rules this checklist applies.
Go through the checklist while you write, not as a pass afterwards.   ③

1. **Constrained values.** Before adding a field that holds a value with a
   constraint, such as an email address, search the code base for a type that
   already owns it, and use that type. If none exists and the constraint is checked
   in more than one place, follow `self-validating-types`.
2. **Comments.** Before writing a comment, check it against
   `comment-why-only`. Often a clearer name is the better fix.
```

① **The trigger.** It tells the agent when to load the skill.

② **The reference to the Definition of Good.** The checklist only names rules. To apply a rule well, the agent needs what is behind the name: the rule itself, its why and its examples. That's what lets it handle a case the checklist doesn't spell out. The skill points to that file instead of copying it, and the later layers read the same file. I had copies at first, and they soon disagreed, as the two email checks will, sooner or later.

③ **The checklist.** It ties each rule to a moment of decision while writing: before adding a field, before writing a comment. At that moment, the rule can still prevent a violation instead of finding it afterwards.

### The limit: probabilistic, not deterministic

Instructions raise the odds that the agent builds a good solution, but they can't guarantee it. The agent follows them most of the time, which leaves room for three kinds of failure:

- **They don't load.** The trigger is a description that the model interprets. If the model doesn't see the match, the skill stays unloaded.
- **They fade.** In a long session, they slip into the middle of the context. Once, the agent admitted it had applied my documentation instructions "only once and only partly".
- **They miss a case.** Even when they're fresh, they're a request. For example, in my architecture setup, the agent put a business rule into the wrong layer, although the placement instructions had existed for weeks.

So instructions give me no proof that the agent actually followed them. I wanted that proof, and for every rule a script can decide, a script can deliver it.

## Check: scripts enforce what they can decide

Many rules in a Definition of Good can be decided by a script.

> A rule a script can decide: `ui-no-adapters`
> {: .callout-title}
>
> My architecture has *adapters*: the code that talks to the outside world, such as a server or the browser's storage. The rule `ui-no-adapters` says that UI components never import an adapter directly; they go through the application layer instead. That way, I can change how data is stored without touching the UI.
>
> Whether a UI file breaks this rule is visible in its import statements, so a tool that follows the imports can check it.
{: .callout .callout-example}

For rules like this, our trade has had the tools for decades: linters, type checkers, architecture checkers, tests with coverage thresholds. Unlike instructions, they give the same code the same verdict, every time.

Checks aren't only for code, either: look for the deterministic part of every discipline. For example, my documentation setup has a script that validates diagram syntax.

But a check only helps if it runs. Telling the agent to run it is an instruction again, probabilistic, with all the limits above.

**Lifecycle hooks** solve this. A hook is a script that the harness itself runs at a fixed point in the agent's workflow, whether the agent thinks of it or not.

The hooks run at three points. The more of the code a check needs to see, the later in the turn it runs:

{% include diagram.html name="check-hooks" alt="Check hooks: the hook before an edit sees the change and prevents, the hook after an edit sees the file and its neighbours and corrects, the hook at the end of the turn sees the whole project and gates" %}

- **Prevent:** the hook rejects the change before anything is written. The agent gets the reason and takes another way.
- **Correct:** a formatter fixes the file on its own. A linter or type checker reports the problem, and the agent fixes it while the change is still fresh.
- **Gate:** in the middle of a change, these checks would fail for no reason, so they run when the agent wants to finish. The gate sends the agent back only once in a row. That way, an intentional red state, such as a failing test in TDD's red step, can't trap it in a loop. Whatever slips through is caught later by a git hook or the CI pipeline.

### The limits: gaming, and rules no script can decide

Checks are reliable, but they have two limits:

- **They can be gamed.** Goodhart's law says that when a measure becomes a target, it stops being a good measure. My agent exposed internal methods so that a module was easier to test, and it wrote tests that mirror the code instead of expressing the rules behind it, which led to a great number of tests. Every check stayed green, while the module lost its boundary and the tests pinned down the implementation.
- **Some rules need judgment.** A script can only see the structure of the code. An import checker can tell you that the UI imports something it shouldn't. It can't tell you whether a rule sits in the right layer, or whether the two email checks from the example mean the same thing. Answering that requires understanding what the code means, and a better tool won't change that.

The usual antidote to gaming is to pair a measure with a second one that catches what gaming the first one breaks, as Andy Grove recommended for management indicators in *High Output Management*. Mutation testing, which changes the code on purpose and checks that a test fails, is such a pair for coverage, and a hook before an edit stops the obvious tricks, such as a lowered coverage threshold. The strongest counterweight is of a different kind, though: a judgment of whether the work serves the purpose behind the measure. So who decides what no script can decide?

## Judge: an agent reviews what no script can decide

Without a third layer, the answer is me, in the review of every pull request. And the hardest part of that review is spotting the places where the agent didn't follow its instructions. They look plausible, and the tests are green, as in the email example. Often the violation is something that's missing, such as an existing type the agent didn't reuse. Mistakes like this are hard to spot, and they hide among many plausible changes. After a few dozen of them, review fatigue sets in, and my attention wears thin. And attention is the scarcest resource in agentic engineering. As Adam Tornhill [puts it](https://adamtornhill.substack.com/p/controlling-the-uncertainty-machine): *"With AI coding, human attention and focus become bottlenecks."* The agent writes code faster than I can read it carefully.

So the third layer hands this job to a separate agent, the **judge**, whose only job is to check the work against the Definition of Good. The **main agent**, the one that writes the code, keeps implementing. Technically, each judge is a subagent: it has its own prompt, its own context and only tools that read and search. When the task is done, the main agent starts the judges with one command, and they run in parallel. A finding looks like this:

> What a judge reports (illustrative example)
> {: .callout-title}
>
> **Medium, introduced:** `invitation-page.ts:42`
>
> **Rule:** `self-validating-types`
>
> **Finding:** The invitation page imports its email check from the sign-up form, although an `Email` type exists.
>
> **Suggested fix:** Accept `Email` instead of a string and remove the import.
{: .callout .callout-example}

### Five design rules make a judge useful

Getting such a judge to work well took several iterations in `estimate`. Five design rules came out of them:

- **Read-only.** The judge reports, and the main agent fixes. Only the main agent knows the goal of the feature, and judges that run in parallel can't overwrite each other's edits.
- **Isolated.** The judge runs as a separate agent. This rule mattered most, and [a later section](#a-separate-judge-finds-what-the-main-agent-misses) explains why.
- **Same standard.** The judge reads the same Definition of Good that the main agent was taught, so it can't bring its own idea of good, and everyone uses the same names for the rules.
- **A clear output.** Every finding has the same fields, so several reports can be merged later. *Introduced* means that this change caused the problem, *pre-existing* that it was there before. That keeps old debt apart from the current change.
- **Respects deliberate exceptions.** Sometimes breaking a rule is the right call. Then a comment in the code names the rule and the reason: `// architecture-exception: <rule> — <reason>`. The judge accepts it, and reports each new one so that a person confirms it.

### Good judgment starts with facts

A language model is a storyteller, and it's easily swayed by a good story: code with confident names, comments and summaries looks right. Human experts have the same weakness. In *Get Better at Anything*, Scott H. Young writes that judgment tends to do worse than statistics *"because our intuition is a great storyteller"*. So I give the judge facts to start from.

The most useful ones are **signals**: scripts that print numbers and never block anything. Mine ranks complex files that change often:

> What a signal reports (illustrative example)
> {: .callout-title}
>
> ```text
> #  file                lines  complexity  changes*  longest function
> 1  invitation-page.ts    240          38        16  validateInvitation (72)
> 2  team-settings.ts      310          41         9  saveSettings (58)
> 3  user.ts               120          12        14  changeEmail (21)
>
> * in the last 12 months
> ```
{: .callout .callout-example}

Why isn't this a check? A check needs a rule with a clear yes or no. `ui-no-adapters` has one: either the import is there, or it isn't. "72 lines" has none: a long function can be fine if it does one thing, and a short one can still do too much. Any limit I pick would block good code in one place and miss bad code in another. It would also invite the agent to game it, Goodhart again: split the function in two, and the number is fine while the design is no better.

So the script only points to a place, and the judge reads the code there and decides whether the number means anything.

## A separate judge finds what the main agent misses

The judge surprised me. Within six weeks, my judges reported about 1,200 findings in about 250 runs:

{% include diagram.html name="findings" alt="Bar chart of the findings by severity: almost 70 High, about 400 Medium, about 700 Low" %}

Of the findings marked as *introduced* or *pre-existing*, roughly two thirds were *introduced* by the change under review, so they had got past both earlier layers. About 40 times, I answered with a request to fix findings. (The numbers are approximate, counted in my transcripts. The same problem can be counted more than once, and there's no comparison without a judge. They show what slips past teach and check. How much quality improved, they can't show.)

The main agent and the judge read the same Definition of Good. So why does the judge find so much that the main agent missed? I had made the judge a separate agent as a plain engineering decision. I now think the separation explains most of what the judge finds. Part of the reason follows from the Teach section: the judge works with [a short, clean context](https://www.trychroma.com/research/context-rot) and [only a few instructions at a time](https://arxiv.org/abs/2507.11538).

The less obvious part matters most, I think: **different goals.** Agents are good at following one goal. The main agent's goal is to implement the feature; the judge's goal is to find violations of the Definition of Good. Most quality rules cost extra effort, so for the main agent they are a secondary goal that gives way under pressure. For the judge, the Definition of Good is its only reason to exist. [A benchmark](https://arxiv.org/abs/2510.20270) shows how strong the pull of the task can be. It uses impossible coding tasks, which an agent can only pass by cheating. In one setup, GPT-5 passed three out of four. Organisations solved this long ago with **separation of duties**: developer and tester, author and reviewer.

## Jury: one judge per aspect

A judge stays sharp only as long as its goal stays narrow. My documentation setup showed me where that ends: while restructuring the docs, the agent dropped two requirements without a word. Every check was green. The judge ran, and it missed both.

It had too much to check: whether the docs meet the Definition of Good, whether they still match the shipped code, and whether an edit lost content. That's several goals and many rules at once, the same problem the main agent has. So I split the judge into three **jurors**, with one aspect each:

{% include diagram.html name="jury" alt="Three jurors examine the same change to the docs: the consistency juror compares the docs with the shipped code, the completeness juror compares the old version with the new version, and the quality juror compares the document with the Definition of Good" %}

A single judge tends to do the easiest of these comparisons: it reads what's there. Finding what's missing takes a search of its own. When I ran the completeness juror on the old change, it flagged both lost requirements, with High severity each.

Several jurors should also make gaming harder, because the work has to satisfy every angle at once.

## Review: the main agent weighs, I decide

The judges find a lot, including small things and old debt, and not all of it matters now. So their findings go through three steps:

- **The command merges.** It collects the jurors' reports, collapses duplicates and sorts the findings by severity. It never rewords or drops one, because it must not become another judge. There's no extra step that re-checks the findings, because so far they were rarely wrong.
- **The main agent weighs.** It knows what the judges deliberately don't: the task, the conversation and the decisions made so far. For each finding it suggests: fix now, later, or not at all.
- **I decide.** The main agent wrote the code, so it may argue findings away. That's why I always see the original findings next to its assessment.

> How the main agent presents findings (simplified)
> {: .callout-title}
>
> **Agent:** The judges found two things.
>
> 1. *The invitation page imports its email check from the sign-up form, although an `Email` type exists* (clean code, Medium). This comes from my change, and the page is part of our task. I suggest fixing it now.
> 2. *The preferences page decides on its own whether a time zone is valid* (architecture, Medium). This was there before, and the backlog item "Move settings rules into the domain" covers it. I suggest leaving it for later.
>
> Shall I fix the first one?
>
> **Me:** Fix both. The second one is small, and we're in that code anyway.
>
> The judges' findings are in italics. Everything else is the main agent's assessment.
{: .callout .callout-example}

## Together, the layers form a Discipline Capability

That completes the path of this post: from a code base that degrades under agentic engineering, through a Definition of Good as the reference point, to a harness that holds the main agent to that reference point. The agent no longer has to guess what makes a solution good, because the decisions are written down, taught and enforced. For each discipline, the parts of the harness form one unit, a **capability**, because it gives the agent competence in one discipline.

Everything in a capability works from the same Definition of Good, so the capability can evolve as a whole when the Definition of Good changes, and it can move to the next project as one package. The main agent sees a capability as a black box and meets it at only four points, its **ports**:

{% include diagram.html name="feature-workflow" alt="Feature implementation workflow: the main agent meets the capability at four ports, before an edit, around an edit and at the end of the turn, on request, and for the findings" %}

The diagram follows one task. The main agent does its own job, implementing the feature, and the capability joins in at its ports:

- **Before an edit,** the instructions load (step 2).
- **Around an edit and at the end of the turn,** the hooks check the work and block violations (step 3).
- **On request,** when the task is done, the judges start (step 5).
- **The findings** come back merged and sorted, and the main agent suggests fixes to me (steps 6 and 7).

Every capability uses the same four ports. So the main agent works the same way whether one discipline is plugged in or five, and I can add a capability for a new discipline without changing the others.

Behind the ports, the parts from the previous sections work together like this:

{% include diagram.html name="capability-anatomy" alt="Capability anatomy: the lanes Teach, Check, Judge and Report behind the four ports, all based on the Definition of Good" %}

| Part | Mechanism |
|---|---|
| Teach: checklist | instructions that load automatically |
| Check: hooks and check scripts | lifecycle hooks that run scripts |
| Judge: jurors | isolated, read-only agents, started by a command |
| Signals | a script the jurors run |
| Report | a command that merges the findings |
| Definition of Good | a document |
| Capability | a package of the harness |
| Review *(outside the capability)* | the main agent, together with me |

Inside, everything hangs on the Definition of Good: each layer reads it, and none restates it. That makes the inside easy to change as I learn, for example:

- When a script can decide a rule, the rule moves from the judge to a check.
- When a judge gets shallow, it becomes a jury.
- When numbers would help, a signal script joins the judge.

None of these changes reaches the main agent, because it meets the capability only at its ports. The feature work goes on as before.

**No layer is enough on its own.** Instructions fade, checks can be gamed and can't read meaning, and a judge only looks at the code after it's written. Each layer catches what the one before lets through. Not every rule needs all of them: a rule a script can decide meets teach and check, and a rule that needs judgment meets teach and judge. But in my project, the quality I was aiming for only came when all three worked together.

I call the whole design, the unit and its layers, the **Discipline Capability: teach, check, judge**.

## The pattern has a price

Like every pattern, the Discipline Capability has a price:

- **Tokens and time.** Every judge run costs both, and a jury multiplies them.
- **Maintenance.** The Definition of Good needs care. If it falls behind, the main agent and the judge enforce an outdated standard together.
- **Gaming.** Judges can be gamed too. Anders Bjarby puts it bluntly in *The Evolution of AI Agentic Thinking* (p. 122): *"Goodhart applies to judges exactly as it applies to metrics."* He calls a body of reviewers like the jury a *Council*, and his answer is co-evolution: *"Given enough generations, agents will evolve solutions that pass Council review while gaming the actual goal. The solution is that the Council evolves too."* (p. 166) So the capability has to evolve with the agent, and the last counterweight remains human attention: the review in which I decide.

## Patterns travel further than skills

Much of the advice I read on agentic engineering asks which skill solves problem X. But a skill is one component. The quality comes from how instructions, hooks, agents and scripts work together. The Discipline Capability is one such pattern, and it contains smaller ones: a *signal, not a gate*; a *shared rubric* for the main agent and the judge; a *jury* with one aspect per juror. I expect a pattern to carry over to other disciplines, repos and harnesses more easily than a skill does.

## A code base someone designed

Back to the email example from the beginning. With the capability in place, the second session would also replace the check in the sign-up form with the new `Email` type. The third session would find that type and use it, instead of depending on the sign-up form. And the judge would be there for the times the checklist fails. The code base would be one someone designed, and the agent would be held to that design. When I look at the code and the docs of `estimate` today, they read the way I would have written them myself.

## Open questions, and your turn

Some questions are still open:

- Is a harness enough? Dex Horthy [says it isn't](https://github.com/humanlayer/advanced-context-engineering-for-coding-agents/blob/main/wsff.md). In my setup, the last word is still a human review, but I don't know yet how much of the code I still have to read myself.
- How does a capability evolve with the agent, as Bjarby's Council must?
- Can a Definition of Good be shared, or is it personal taste?
- How do I keep the harness affordable?

Those are for the next posts. If you want to try the pattern, start with the discipline where quality hurts most and write its Definition of Good first. Then add the layers as their limits bite, and don't stop halfway. And now it's your turn: which patterns have you found in your harness, and where do they break? If you've seen this one elsewhere, tell me at [feedback@agiledojo.de](mailto:feedback@agiledojo.de). So far, it's a proto-pattern: I know of one use, my own project, and by the usual rule, a pattern needs three.

## Sources

- Beck, Kent: [Augmented Coding & Design: The Genie Eats the Seed Corn](https://newsletter.kentbeck.com/p/augmented-coding-and-design), 3 May 2025.
- Horthy, Dex: [Why Software Factories Fail, or: harness engineering is not enough](https://github.com/humanlayer/advanced-context-engineering-for-coding-agents/blob/main/wsff.md), HumanLayer, 2026.
- Böckeler, Birgitta: [Harness engineering for coding agent users](https://martinfowler.com/articles/harness-engineering.html), martinfowler.com, 2 April 2026.
- Liu et al.: [Lost in the Middle: How Language Models Use Long Contexts](https://arxiv.org/abs/2307.03172), TACL 2024.
- Jaroslawicz et al.: [How Many Instructions Can LLMs Follow at Once?](https://arxiv.org/abs/2507.11538), NeurIPS 2025 Workshop on Evaluating the Evolving LLM Lifecycle.
- Grove, Andrew S.: *High Output Management*, Random House, 1983.
- Tornhill, Adam: [Controlling the Uncertainty Machine: Do You Still Need to Read AI Code?](https://adamtornhill.substack.com/p/controlling-the-uncertainty-machine), 20 August 2026.
- Young, Scott H.: *Get Better at Anything: 12 Maxims for Mastery*, Harper Business, 2024.
- Hong, Troynikov, Huber (Chroma): [Context Rot: How Increasing Input Tokens Impacts LLM Performance](https://www.trychroma.com/research/context-rot), July 2025.
- Zhong, Raghunathan, Carlini: [ImpossibleBench: Measuring LLMs' Propensity of Exploiting Test Cases](https://arxiv.org/abs/2510.20270), ICLR 2026.
- Bjarby, Anders: *The Evolution of AI Agentic Thinking: From Corporate Cosplay to Self-Constructing Ecologies*, Kindle edition, 2026, pp. 122 and 166.

> How this post was made
> {: .callout-title}
>
> The pattern, the experience and the opinions are mine. I worked on the text section by section with Claude Code, which also drew the diagrams. The header picture was made with ChatGPT. I checked everything and take responsibility for it.
{: .callout .callout-info}
