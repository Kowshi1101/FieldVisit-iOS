# FieldVisit — Works without signal

**Time budget:** About 60 minutes.

A field agent visits small shops all day, often without a signal. They need to log visits, see today's visits, and trust that network failures won't lose their work.

## Core requirements

- Build two screens: today's visits and a form to log a visit.
- Capture the shop name, outcome, and a note.
- Save visits on the phone, including when offline. Visits must survive app restarts.
- Show whether each visit has synced.
- Sync to a fake endpoint or local stub. Retry failed syncs.

## Optional stretches

- Attach a shop-front photo to each visit.
- Test the sync and retry logic.
- Link a short screen recording from the README.

Skipping stretches carries no penalty.

## Development and submission

- Choose Swift, Kotlin, React Native, or Flutter. A simulator or emulator is fine. No store account is needed.
- Use Codex to build the app. You can ask it to read this brief, propose a plan, and then challenge that plan.
- Aim for one command to run the app. Document how to run it in the README and describe one thing you would change next.
- Publish in a public Git repository without secrets or employer code.
- If time runs out, submit what works and explain where you stopped.

## Review criteria

Reviewers will check whether the app runs, whether they can follow the implementation, how you verified your work, and what you would do differently. One or two tests are welcome.
