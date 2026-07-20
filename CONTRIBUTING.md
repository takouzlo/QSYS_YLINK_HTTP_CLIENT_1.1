# Contributing to QSYS_YLINK_HTTP_CLIENT

First off, thank you for considering contributing to this project! 🙏  
It's people like you that make the Q-SYS community a great place to learn,
share, and grow.

## 🛠️ How Can I Contribute?

### Reporting Bugs
- Open an **Issue** with the `bug` label.
- Include: Q-SYS Designer version, Yealink AVHub firmware, and a clear
  description of the problem.
- If possible, attach the **Q-SYS Core log** output.

### Suggesting Enhancements
- Open an **Issue** with the `enhancement` label.
- Describe the use case and why it would benefit the community.

### Pull Requests
1. Fork the repository.
2. Create a feature branch:
```bash
git checkout -b feature/my-awesome-feature
```
3. Commit your changes with a clear message (see Commit Convention).
4. Push to your fork and open a Pull Request against the main branch.
5. Wait for review — we'll provide feedback within a few days.
## 📝 Commit Convention
We follow a simplified Conventional Commits style:
|Type|Description|
|--|--|
|feat|A new feature|
|fix|A bug fix|
|docs|Documentation only changes|
|style|Formatting, no code logic change|
|refactor|Code change that neither fixes a bug nor adds a feature|
|chore|Maintenance / tooling|

### Example:
```bash
feat(auth): add token refresh mechanism
```

## 🧪 Code Style
- Lua code should be indented with 2 spaces.
- Use local variables wherever possible (no global pollution).
- Add comments for every public function.
- Keep functions small and focused (single responsibility).
## 📦 Testing Your Changes 
Before submitting a PR:

1. Import the modified **.qsys.lua** file into Q-SYS Designer.
2.  Verify all controls work as expected with a real Yealink AVHub.
3. Check the Q-SYS Core log for errors or warnings.

## 💬 Community Guidelines

- Be respectful and inclusive.
- Assume good intentions.
- Help others learn — we were all beginners once.

---


Thanks again for helping make this project better! 🚀