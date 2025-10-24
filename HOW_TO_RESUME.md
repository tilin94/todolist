# How to Resume Work - Quick Start Guide

This guide explains how to resume work on this project at any time.

---

## 📍 Step 1: Check Current Status

### Option A: Quick Status Check

```bash
# View current phase from PROJECT_PLAN.md
head -15 PROJECT_PLAN.md

# Check git tags to see completed phases
git tag -l
```

### Option B: Detailed Status

1. Open `PROJECT_PLAN.md`
2. Check the **Progress Tracking** table
3. Find the first phase marked 🔴 Not Started or 🟡 In Progress

---

## 📋 Step 2: Review Current Phase Tasks

Once you know the current phase (e.g., Phase 3):

```bash
# Open the phase tasks file
cat PHASE_3_TASKS.md

# Or open in your editor
vim PHASE_3_TASKS.md
```

**Look for**:
- [ ] Unchecked tasks = Work remaining
- [x] Checked tasks = Work complete
- ❌ Tasks marked for rework

---

## 🎯 Step 3: Understand Your Role

Check `AGENT_RESPONSIBILITIES.md` for your specific duties:

- **product-owner-process-steward**: Validate, review, approve
- **tdd-orchestrator**: Write tests first, enforce TDD
- **ui-designer**: Mobile-first design, accessibility
- **rails-expert**: Implementation, optimization

---

## 🚀 Step 4: Start Working

### For product-owner-process-steward

**Primary Role**: Validation and oversight

```bash
# 1. Review current phase progress
cat PHASE_N_TASKS.md

# 2. Check what's been completed
git log --oneline --since="1 week ago"

# 3. Validate deliverables against docs
# Compare implementation with docs/ARCHITECTURE.md, NOTES.txt, etc.

# 4. Update task checkboxes
# Edit PHASE_N_TASKS.md
# - [x] for completed validated work
# - [ ] ❌ REWORK NEEDED for issues found

# 5. Create completion report when phase done
# Use template from AGENT_RESPONSIBILITIES.md
```

### For tdd-orchestrator

**Primary Role**: Test-first development

```bash
# 1. Check current phase test requirements
grep -A 10 "tdd-orchestrator" PHASE_N_TASKS.md

# 2. Write failing test (RED)
# Create spec file
# Run: bundle exec rspec spec/path/to/new_spec.rb
# Verify it fails

# 3. Coordinate with rails-expert for implementation (GREEN)

# 4. Review and refactor (REFACTOR)

# 5. Verify coverage
COVERAGE=true bundle exec rspec
```

### For ui-designer

**Primary Role**: Design and frontend

```bash
# 1. Check UI tasks for current phase
grep -A 10 "ui-designer" PHASE_N_TASKS.md

# 2. Review design requirements
cat docs/UI_DESIGN_SYSTEM.md  # If created

# 3. Implement mobile-first
# Start with 320px viewport
# Test responsive breakpoints

# 4. Verify accessibility
# Check color contrast, keyboard nav, screen reader
```

### For rails-expert

**Primary Role**: Backend implementation

```bash
# 1. Check implementation tasks
grep -A 10 "rails-expert" PHASE_N_TASKS.md

# 2. Follow TDD (work with tdd-orchestrator)
# Wait for tests before implementing

# 3. Implement following Rails conventions

# 4. Run tests frequently
bundle exec rspec

# 5. Check for N+1 queries
# Use bullet gem or rack-mini-profiler
```

---

## 📊 Step 5: Track Your Progress

### Update TODO List (product-owner-process-steward)

```bash
# Edit the phase tasks file
vim PHASE_N_TASKS.md

# Mark completed:
- [x] Task description

# Mark for rework:
- [ ] Task description  ❌ REWORK NEEDED
**Reason**: Explanation here
```

### Update Project Plan (product-owner-process-steward)

When a phase is complete:

```bash
# Edit PROJECT_PLAN.md
vim PROJECT_PLAN.md

# Update progress table:
| Phase N: Name | 🟢 Complete | v0.N-milestone | 2025-10-XX |
```

---

## 🔍 Step 6: Validate Before Moving On

### Before Completing a Phase (product-owner-process-steward)

Use the validation checklist:

```markdown
## Phase N Validation Checklist

### Deliverables
- [ ] All items from "Deliverables Checklist" present
- [ ] Code matches docs/ specifications
- [ ] Tests passing (coverage target met)

### Documentation Alignment
- [ ] Implementation matches docs/ARCHITECTURE.md
- [ ] Workflow matches docs/SYNC_WORKFLOW.md
- [ ] Variables match README.md

### Quality Gates
- [ ] All tasks in PHASE_N_TASKS.md checked ✅
- [ ] No ❌ REWORK NEEDED items remaining
- [ ] Git commit follows convention
- [ ] Git tag created: vX.Y-milestone

### Team Readiness
- [ ] All agents report completion
- [ ] No blocking issues
- [ ] Next phase reviewed
```

Only proceed to next phase when ALL items checked ✅

---

## 🏷️ Step 7: Git Workflow

### Check Current State

```bash
# See what's been committed
git log --oneline -10

# See current branch
git branch

# See all tags (completed phases)
git tag -l
```

### Create Commits (rails-expert leads, product-owner-process-steward validates)

```bash
# Stage changes
git add .

# Create commit (conventional format)
git commit -m "feat(area): description

- Detail 1
- Detail 2

References: docs/FILE.md

🤖 Generated with Claude Code"

# product-owner-process-steward: Validate commit message
git log -1 --format=%s
# Should match: ^(feat|fix|docs|test|refactor|perf|chore)
```

### Create Phase Milestone (product-owner-process-steward)

```bash
# After validating phase completion
git tag -a v0.N-milestone -m "Phase N: Phase Name Complete"

# Verify tag
git tag -l
git show v0.N-milestone
```

---

## 🔄 Step 8: Coordinate with Other Agents

### Communication Pattern

When one agent completes their part:

```markdown
## Agent Update - YYYY-MM-DD HH:MM

**From**: agent-name
**Phase**: N - Phase Name
**Status**: Complete / In Progress / Blocked

**Completed**:
- Task X.Y: Description

**Handoff to**: next-agent-name
**Next Steps**: What they should do next

**Notes**: Any important context
```

### Example Coordination Flow

**Phase 4 (Sync Engine) Typical Flow**:

1. **tdd-orchestrator** → Writes failing spec for PullService
2. **rails-expert** → Implements minimal code to pass
3. **tdd-orchestrator** → Verifies green, suggests refactoring
4. **rails-expert** → Refactors while keeping tests green
5. **product-owner-process-steward** → Validates against docs/SYNC_WORKFLOW.md
6. Repeat for next feature

---

## 📝 Step 9: Document as You Go

### Update Phase Tasks

```bash
# As tasks complete
vim PHASE_N_TASKS.md

# Add notes for tricky parts
- [x] Task 3.2: Circuit Breaker
  **Note**: Had to adjust timeout from 30s to 60s for stability
  **Reference**: NOTES.txt:121
```

### Create Completion Report (product-owner-process-steward)

```bash
# When phase complete
mkdir -p reports
vim reports/PHASE_N_COMPLETION.md

# Use template from AGENT_RESPONSIBILITIES.md
```

---

## 🚨 Step 10: Handle Issues & Rework

### If You Find a Problem (product-owner-process-steward)

1. **Uncheck the task**:
   ```markdown
   - [ ] Task 2.1: TodoList Model  ❌ REWORK NEEDED
   ```

2. **Document the issue**:
   ```markdown
   **Rework Reason** (YYYY-MM-DD):
   - Missing validation for X
   - Reference: docs/ARCHITECTURE.md:134
   - Assigned to: rails-expert
   ```

3. **Notify responsible agent**:
   ```markdown
   **Action Required**: @rails-expert
   - Fix validation issue
   - Rerun tests
   - Notify when complete
   ```

4. **Track resolution**:
   ```markdown
   **Rework Completed** (YYYY-MM-DD):
   - Fixed validation
   - Tests passing
   - Re-validated and approved
   - [x] Task complete
   ```

---

## 🎯 Quick Command Reference

```bash
# Check current status
cat PROJECT_PLAN.md | head -30

# View current phase tasks
ls PHASE_*_TASKS.md
cat PHASE_N_TASKS.md

# Check git progress
git tag -l
git log --oneline -10

# Run tests
bundle exec rspec
COVERAGE=true bundle exec rspec

# Check coverage
open coverage/index.html

# View documentation
ls docs/
cat docs/ARCHITECTURE.md

# Search for placeholders (Phase 8)
grep -r "{{[A-Z_]*}}" NOTES.txt README.md docs/

# Run benchmarks (Phase 8)
rake benchmark:all

# Security scan (Phase 9)
bundle exec brakeman
bundle exec bundle-audit check
```

---

## 📚 Key Files Reference

| File | Purpose | Who Updates |
|------|---------|-------------|
| `PROJECT_PLAN.md` | Overall project status | product-owner-process-steward |
| `PHASE_N_TASKS.md` | Detailed phase tasks | All agents (via product-owner-process-steward) |
| `AGENT_RESPONSIBILITIES.md` | Agent roles & duties | product-owner-process-steward |
| `HOW_TO_RESUME.md` | This file | product-owner-process-steward |
| `config/metrics.yml` | Actual measured values | product-owner-process-steward (Phase 8) |
| `reports/PHASE_N_COMPLETION.md` | Phase completion reports | product-owner-process-steward |
| `docs/*.md` | Technical specifications | Reference only (do not modify) |
| `NOTES.txt` | Design decisions | Reference only (replace placeholders Phase 8) |
| `README.md` | Setup instructions | Reference only (replace placeholders Phase 8) |

---

## ✅ Success Checklist

Before ending a work session:

- [ ] Current work committed (if at stopping point)
- [ ] PHASE_N_TASKS.md updated with progress
- [ ] Any blockers documented
- [ ] Next steps clear for next session
- [ ] Coordination notes left for other agents

---

## 🆘 Getting Unstuck

### If you're unsure what to do:

1. Check `PROJECT_PLAN.md` for current phase
2. Read `PHASE_N_TASKS.md` for your agent's tasks
3. Review `AGENT_RESPONSIBILITIES.md` for your role
4. Look at completed phases for examples
5. Reference `docs/` for technical specs

### If you need to restart a phase:

```bash
# Reset to previous milestone
git reset --hard v0.N-milestone

# Review what was done
git log v0.N-milestone

# Start fresh from there
```

---

## 🎓 Learning Resources

- **Rails Guides**: https://guides.rubyonrails.org/
- **RSpec**: https://rspec.info/
- **DaisyUI**: https://daisyui.com/
- **Conventional Commits**: https://www.conventionalcommits.org/

---

**Ready to work?** → Go to Step 1 and check your current phase! 🚀
