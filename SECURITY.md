# Security policy

## Supported versions

zero-structured-log has no releases yet.
Only the latest commit on `main` receives security fixes.

## Reporting a vulnerability

Please do not open a public issue for a security problem.
Report it through [GitHub private vulnerability reporting](https://github.com/tkm1988/zero-structured-log/security/advisories/new) instead.

Please include:

- The affected file and function
- Steps or input that reproduce the problem
- The impact you expect

You will get a first reply within 7 days.
This is a personal project, so a fix may take longer.

## Scope

These areas are the most sensitive:

- Request ID randomness in `src/request_id.0`
- Validation of the incoming `X-Request-ID` header
- JSON escaping in `src/zero_structured_log.0`, which keeps log lines from being forged

Problems in zerolang itself, such as its random number source, belong to [vercel-labs/zerolang](https://github.com/vercel-labs/zerolang).
