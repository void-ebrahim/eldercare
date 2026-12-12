# Caregiver records assistant

## Scope and design — 2026-12-12

The caregiver can ask in Arabic or English about the selected, actively linked elder's saved records. The assistant supports a daily summary, today's medication schedule and dose logs, unrecorded doses, latest readings, unresolved alerts, and the latest shared location. Suggested questions make the supported topics discoverable.

This version is a deterministic records assistant, not a trained ML model or a generative medical chatbot. It never diagnoses, assesses whether a measurement is safe, recommends treatment, changes a dose, or claims that an unrecorded dose was missed. Unsupported questions receive an explanation of the available topics. Historical periods outside today's schedule/latest records are explicitly unsupported.

## Data flow and access

`CareScope → CareController → authorized CareSnapshot → CaregiverAssistant → conversation UI`

The existing Supabase repository and RLS determine which records the caregiver can read. The assistant adds no database tables, API keys, cloud services, outbound messages, or writes. Medication/readings/alert records are scoped again to the selected elder. The existing medication calendar is shared so schedules follow the same weekdays, start/end dates, archiving and Cairo calendar as the elder's medication screen.

The conversation lives only in screen memory. Changing the account, role, selected elder or link clears it; loss of data access clears it too. Leaving the screen discards it. Replies are snapshots at the displayed answer time, with source-record timestamps; refreshing records does not rewrite earlier replies. New questions are disabled during loading or errors.

## Delivery plan

1. Extract the shared medication-day helper while retaining its elder-screen API.
2. Add the pure Dart intent/answer engine with factual, missing-data and unsupported-question responses.
3. Add a dedicated caregiver screen, elder selector, suggested questions, text composer, refresh and clear controls; link it from the home screen.
4. Review record scoping, session changes, empty/error/loading states, language handling and small-screen layout.
5. Format changed Dart files, run static analysis and produce an Android debug build. Per the user's instruction, do not add or execute tests and do not create sample accounts or medical records.

## Future model and watch integration

An ML fall classifier is a separate feature requiring an accessible movement data source, a compatible dataset, model evaluation and device integration. This assistant can later explain a saved model alert without treating it as a medical diagnosis. Infinix XW3E uses My Health; access from Elder Care to its health or raw movement data has not been established. No watch integration is claimed by this change.

## Verification

Static analysis completed without issues, and the Android debug APK built successfully. No tests were added or executed and no sample data was written. Live account/device interaction has not been verified for this new screen. The shared medication calculation retains the existing elder screen's public API.
