# Claude Code Half-Day Training Course

**Duration:** 4 Hours
**Note:** This is a separate four-hour variant with its own lab numbering. The current five-hour course follows the eight labs in `lab_handout.md`; the lab names below map to that handout's in-class and take-home labs by topic, not by number.
**Format:** Instructor-led with hands-on exercises
**Delivery:** In-person or virtual
**Target Audience:** Professional software developers with command-line experience

---

## Course Overview

This intensive half-day workshop gets professional developers productive with Claude Code immediately. Participants will learn to leverage AI-powered development assistance for real-world coding tasks across multiple languages and frameworks. The course emphasizes practical, hands-on learning with realistic project scenarios.

### Learning Objectives

By the end of this course, participants will be able to:

- Navigate Claude Code's interface and operation modes effectively
- Use AI assistance to explore and understand unfamiliar codebases
- Generate comprehensive tests and documentation with minimal effort
- Refactor legacy code using modern patterns and best practices
- Integrate Claude Code into professional git workflows
- Create custom workflows with CLAUDE.md files and Skills
- Apply advanced features like Plan Mode for complex development tasks

---

## Prerequisites

### Required
- Active Claude subscription (Pro, Max 5x, Max 20x, Team, or Enterprise) **or** API credits via the Claude Console
- Claude Code installed (`curl -fsSL https://claude.ai/install.sh | bash` or Homebrew / WinGet)
- Command-line proficiency
- Git workflow familiarity
- Development environment with Python 3.x, Node.js, or Java 17+

### Recommended
- Experience with at least one of: Flask, Spring Boot, TypeScript, or Grails
- Basic understanding of web development concepts
- Text editor or IDE of choice

---

## Course Agenda

### Module 1: Foundations (45 minutes)
*Getting productive immediately*

**Topics:**
- Installation verification and setup (native installer, Homebrew, WinGet, npm legacy)
- Interface basics and operation modes (Command, Auto-Accept, Plan, Auto)
- Subscription tiers (Pro / Max / Team / Enterprise) and cost management
- Surfaces overview (CLI, Desktop *Code* tab, Web, IDE plugins, Slack / Chrome / iOS / GitHub Actions / GitLab)
- Core capabilities overview

**Hands-on Lab:**
- **Lab 1: First Interaction** (10 min)
  - Basic interaction and interface navigation
  - Project overview and file exploration
  - Natural language prompting fundamentals

**Key Takeaway:** Claude Code understands your codebase contextually and responds to natural language instructions.

---

### Module 2: Code Understanding & Exploration (60 minutes)
*Accelerate learning of unfamiliar codebases*

**Topics:**
- Architecture analysis techniques
- Technology stack identification
- Dependency tracing and flow mapping
- File referencing with `@` syntax
- Multi-language support demonstration

**Hands-on Labs:**
- **Lab 2: Code Exploration** (20 min)
  - Choose from real-world projects: Spring Boot PDF service, Legacy Grails application, TypeScript web app, or Flask API
  - Analyze architecture and identify key components
  - Trace request flows and understand configuration

**Instructor Demos:**
- Modern Spring Boot project (certificate-service)
- Legacy Grails/Groovy modernization scenario (shopping-service)
- Working with unfamiliar frameworks as an expert guide

**Key Takeaway:** Claude Code accelerates understanding of complex or unfamiliar codebases, acting as an expert guide across any technology stack.

---

### Break (15 minutes)

---

### Module 3: Development Acceleration (75 minutes)
*Testing, documentation, and refactoring workflows*

**Topics:**
- Automated test generation (unit, integration, edge cases)
- Documentation creation (README, API docs, architecture guides)
- Legacy code modernization strategies
- Git integration (commits, branches, pull requests)
- Multi-tool workflows and parallel execution

**Hands-on Labs:**
- **Lab 3: Test Generation** (15 min)
  - Generate comprehensive test suites with proper mocking
  - Identify and test edge cases automatically
  - Run and validate generated tests

- **Lab 4: Documentation Creation** (15 min)
  - Generate professional README files
  - Create API documentation
  - Add meaningful code comments

- **Lab 5: Legacy Code Refactoring** (20 min)
  - Modernize code with current language features
  - Improve error handling and security
  - Apply performance optimizations

**Instructor Demos:**
- The "branch-first" workflow for safe experimentation
- Commit message generation and PR creation
- Security vulnerability remediation workflow
- Major refactoring with test safety net (flask-api project)

**Key Takeaway:** Maintain high code quality and comprehensive documentation with minimal manual effort while safely modernizing legacy systems.

---

### Module 4: Advanced Features & Customization (60 minutes)
*Power user capabilities and workflow automation*

**Topics:**
- Plan Mode and Output Styles for complex / pedagogical work
- CLAUDE.md project memory + the AGENTS.md bridge pattern
- **Skills** as the modern path for team workflows (custom commands now merged into skills)
- Effort levels and extended thinking for architectural decisions
- Context management and conversation resumption
- Auto Mode as the recommended escape hatch (replaces `--dangerously-skip-permissions`)
- Working with images (UI mockups, error screenshots, diagrams)

**Hands-on Lab:**
- **Lab 6: Advanced Workflows** (30 min)
  - Use Plan Mode for complex feature additions
  - Create CLAUDE.md with project standards (and the AGENTS.md bridge if applicable)
  - Build a Skill (with optional `.claude/commands/` backwards-compatibility demo)
  - Implement comprehensive application improvements
  - Practice the complete development cycle with git integration

**Instructor Demos:**
- Skills showcase: Java modernization, Spring scaffolding, security reviews — and the legacy `.claude/commands/` form for contrast
- Statusline configuration for persistent context
- Image analysis workflows (wireframe to code)
- Git worktrees for parallel development sessions
- MCP integration examples (Context7 for latest docs, GitHub integration)

**Key Takeaway:** Customize Claude Code to match your team's workflows and leverage advanced features for sophisticated development scenarios.

---

### Module 5: Team Integration & Best Practices (25 minutes)
*Professional workflows and collaboration*

**Topics:**
- Effective prompting strategies
- Best practices for AI-assisted development
- Team collaboration with shared configurations
- Permission management and security controls
- Common issues and troubleshooting

**Discussion:**
- Sharing CLAUDE.md configurations across teams
- Establishing team conventions for AI assistance
- Code review practices for AI-generated code
- Integration with existing development workflows

**Key Takeaway:** Successfully integrate Claude Code into professional team environments with proper guardrails and shared conventions.

---

## Course Materials Provided

### Included Resources
- Complete slide deck (PDF/PowerPoint export)
- Comprehensive lab handout with all exercises
- Real-world sample projects across multiple languages:
  - **Python:** Flask weather app, intentionally poor-quality API for refactoring
  - **JavaScript/TypeScript:** Interactive lyrics trainer with test suite
  - **Java:** Modern Spring Boot PDF service, legacy Grails application
- Custom slash command examples ready to use
- Detailed instructor guide with specific demo scenarios
- Access to course GitHub repository

### Post-Course Access
- Lifetime access to course repository and updates
- Links to official Claude Code documentation
- Community resources and support channels

---

## Practical Outcomes

Participants will leave the course with:

1. **Immediate Productivity:** Working knowledge of Claude Code for daily development tasks
2. **Real Examples:** Completed exercises across multiple technology stacks
3. **Reusable Configurations:** Custom CLAUDE.md files and Skills
4. **Best Practices:** Professional workflows for AI-assisted development
5. **Team Resources:** Materials to share with colleagues for consistent adoption

---

## Subscription Tiers Overview

*For participant planning purposes*

- **Pro** ($20/mo): ~10-40 prompts per 5 hours, Sonnet (current default model)
- **Max 5x** ($100/mo): ~50-200 prompts per 5 hours, Sonnet or Opus
- **Max 20x** ($200/mo): ~200-800 prompts per 5 hours, Sonnet or Opus
- **Team**: shared seats, central billing, admin controls
- **Enterprise**: SSO, audit, custom retention; supports Bedrock / Vertex / Foundry routing

*Limits reset every 5 hours. For intensive training days, Max plans (or above) recommended. API path with pre-paid credits via the Claude Console is also supported.*

---

## Instructor Information

**Kenneth Kousen**
Author, Speaker, Java & AI Expert
Kousen IT, Inc.

- Email: ken.kousen@kousenit.com
- Website: https://kousenit.com
- Blog: https://kousenit.org
- Newsletter: *Tales from the jar side* (https://kenkousen.substack.com)

**Social Media:**
- Twitter: [@kenkousen](https://twitter.com/kenkousen)
- Mastodon: [@kenkousen@foojay.social](https://foojay.social/@kenkousen)
- Bluesky: [@kousenit.com](https://bsky.app/profile/kousenit.com)

---

## Technical Requirements

### For Participants
- Laptop with administrator access for installations
- Stable internet connection (especially for virtual delivery)
- Claude subscription with API key configured
- Git installed and configured
- Development environment for at least one language: Python 3.x, Node.js 18+, or Java 17+
- Terminal/command-line application

### For Venue (In-Person)
- Projector/screen for presentation
- Reliable Wi-Fi for all participants
- Power outlets accessible for all participants
- Whiteboard or flip chart for discussions

### For Virtual Delivery
- Video conferencing platform (Zoom, Teams, etc.)
- Screen sharing capabilities
- Breakout room support for group exercises
- Chat functionality for questions

---

## Customization Options

This half-day course can be tailored to your organization's specific needs:

- **Language/Framework Focus:** Emphasize Python, JavaScript, Java, or other stacks
- **Legacy Modernization Track:** Extra focus on updating older codebases
- **Security & Compliance:** Additional coverage of permission controls and security workflows
- **Team Workflow Integration:** Skills (and legacy `.claude/commands/`) specific to your team's processes
- **Follow-up Sessions:** Advanced workshops or consultation for implementation

---

## Success Metrics

Organizations typically see:

- **Faster Onboarding:** New developers understand codebases 3-5x faster
- **Higher Code Quality:** Comprehensive test coverage and documentation become standard
- **Reduced Technical Debt:** Systematic refactoring of legacy code
- **Increased Productivity:** Routine coding tasks completed with AI assistance
- **Better Knowledge Sharing:** Standardized workflows through shared CLAUDE.md files

---

## Next Steps

To schedule this training for your team:

1. Contact Ken Kousen at ken.kousen@kousenit.com
2. Discuss your team's specific needs and goals
3. Confirm participant count and preferred delivery format
4. Schedule training date(s)
5. Receive pre-course setup instructions for participants

**Questions?** Feel free to reach out for a consultation to determine if this training is right for your organization.

---

*Course repository: https://github.com/kousen/claude-code-training*
*Claude Code documentation: https://docs.anthropic.com/en/docs/claude-code*
