# Security policy

## Reporting a vulnerability

Please do not open a public issue for a security problem. Report it privately:

- Use GitHub's private vulnerability reporting on the repository's Security tab, or
- email aaron@ghent.net.nz.

Include the version or commit, the platform, the steps to reproduce, and the impact you expect. You will get an acknowledgement, and we will agree on a disclosure date before anything is published.

## Scope

Reports are welcome for:

- Exposure of stream keys, SMB passwords, or other credentials, in logs, exports, process arguments, or storage.
- Input that lets a file path, URL, or LUT file run code or reach files it should not.
- Problems in the native Android, iOS, macOS, Windows, or Linux code.

## Known limitations

These are documented and not treated as new vulnerabilities:

- On iOS, macOS, Windows, and Linux, SMB passwords and broadcast details are kept in a local file (`secrets.json`) that is not encrypted. See [docs/privacy.md](docs/privacy.md).
- Stream keys are passed to the encoder as command-line arguments while a broadcast runs. Other users on the same machine may be able to read them.
