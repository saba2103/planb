# P12a-fix · Slack suggestions open the edit screen
**Phase 11 · Science-backed revamp.** **Needs:** P12a, P12b, P14c. **Decisions:** D03, plus Saba's answers to Q29 and Q30.

~~~text
Read AGENTS.md, docs/decisions.md ("Home" and D03), docs/figma-map.md (R1 Home), docs/build-log.md (P05b, P12a, P12b). Write your implementation plan first (see AGENTS.md). Follow "How builds run" and "Your report" in AGENTS.md.

Goal: tapping a suggestion on the Home slack note shows the change before it is saved.

Design: no new frames. The slack note card looks the same (R1 Home https://www.figma.com/design/5QrQkbj2GES106rhZHk2P9/Plan-B?node-id=2195-75162), and the edit screen is the existing Edit Task screen.

Build:
1. Tapping "Shorten X" opens the existing Edit Task screen for that task with the suggested shorter duration already filled in. Tapping "Move Y to tomorrow" opens it with tomorrow's date filled in. Everything else keeps the task's current values.
2. Nothing is written until the user saves. Closing or cancelling leaves the task unchanged. Saving uses the screen's normal save flow; for a repeating task that includes its normal "this task / this and following / all" choice.
3. Remove the one-tap apply and its Undo SnackBar from the slack suggestions, and any code only they used. Other Undo flows on Home (such as the past-task check-in) stay as they are.
4. Pass the suggestion through the existing go_router edit route in a typed way that also works on web, including a page refresh (falling back to the task's saved values is fine). No task titles in URLs or analytics.
5. The countdown payoff card stays hidden when countdown_format is off and during evening wind-down (Q29). This should already be the behaviour: make sure a test covers both states, and change code only if it isn't.
6. Remove the PRODUCT-QUESTION comments for Q29 and Q30 if there are any.

Acceptance criteria:
- [ ] Widget tests: each suggestion opens the edit screen with the right value filled in; cancelling writes nothing; saving writes the change; a repeating task gets its normal choice.
- [ ] Widget tests: payoff card hidden with the countdown off and during wind-down.
- [ ] Goldens in light and dark for the edit screen opened from a suggestion; existing Home goldens unchanged.
- [ ] Works on Android, iOS and web; offline.
- [ ] plan/runner/reports/P12a-fix.json is written and docs/build-log.md has a P12a-fix entry.
~~~
