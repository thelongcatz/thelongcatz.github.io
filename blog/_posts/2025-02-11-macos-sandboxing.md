---
layout: post
tags: [macos]
---
# Sandboxing in macOS

This is my writings on my attempt to understand the sandboxing mechanism in macOS, and how it may be utilised to construct a defence against untrusted code.

# Experiment – Autodesk AutoCAD 2025.1
OS: Monterey

This program utilises IPC (TCP over localhost apparently) for licence verification.

However, IPC appears to fail even with `allow default` explicitly enabled.

Observation: either the built-in `no-internet` or including `system.sb` fixes the issue.

But why?

# References
- [Apple Sandbox Guide v1.0 - Reverse Engineering (PDF)](https://reverse.put.as/wp-content/uploads/2011/09/Apple-Sandbox-Guide-v1.0.pdf)
- [The Apple Sandbox - Independent Security Evaluators (PDF)](https://www.ise.io/wp-content/uploads/2017/07/apple-sandbox.pdf)
- [Sandboxing a third-party macOS app to restrict writing to one folder](https://7402.org/blog/2020/macos-sandboxing-of-folder.html)
- [Sandboxing code on MacOS \| Lucas Wiman](https://lucaswiman.github.io/2023/06/04/macos-sandbox.html)
- [sandbox-exec: deny network access but allow socket - Stack Overflow](https://stackoverflow.com/a/46115510)
- [Run code in a macOS Sandbox \| myByways](https://www.mybyways.com/blog/run-code-in-a-macos-sandbox)
- [A quick glance at macOS' sandbox-exec - Julio Merino (jmmv.dev)](https://jmmv.dev/2019/11/macos-sandbox-exec.html)
- [GitHub - BrianSwift/macOSSandboxBuild: Profiles to build software in a sandboxed environment on macOS](https://github.com/BrianSwift/macOSSandboxBuild)