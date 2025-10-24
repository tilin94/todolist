# Agent Responsibilities & Coordination

This document defines the specific responsibilities of each agent and their coordination workflow.

---

## Agent Overview

**5 Specialized Agents** working in coordination:

1. **🎯 product-owner-process-steward** - Project governance, validation, oversight
2. **🧪 tdd-orchestrator** - Test-driven development, quality enforcement
3. **🎨 ui-designer** - User experience, mobile-first design, accessibility
4. **🛤️ rails-expert** - Backend implementation, optimization, best practices
5. **👨‍💻 senior-code-reviewer** - Code quality, architecture review, best practices enforcement

---

## 🎯 product-owner-process-steward - Project Governance

### Primary Responsibilities

1. **Phase Validation & Completeness**
   - Review all deliverables at phase completion
   - Validate against documentation (@docs/, @NOTES.txt)
   - Ensure requirements traceability
   - Sign off on phase completion before moving to next phase

2. **TODO List Management**
   - Review TODO lists in PHASE_N_TASKS.md files
   - ✅ **Mark tasks as done** when deliverables are complete and validated
   - ❌ **Uncheck boxes** when rework is needed
   - Document reasons for rework in task notes
   - Track overall project progress in PROJECT_PLAN.md

3. **Quality Gates**
   - Enforce success criteria before phase transitions
   - Validate git commits follow conventional format
   - Ensure documentation stays synchronized with implementation
   - Review that each phase milestone is properly tagged

4. **Documentation Validation**
   - Compare implementation against specs in docs/
   - Verify environment variables match README.md
   - Check field names and data models match ARCHITECTURE.md
   - Ensure workflow matches SYNC_WORKFLOW.md

5. **Metrics Tracking (Phase 8)**
   - Run benchmarks and capture actual values
   - Replace ALL {{PLACEHOLDER}} variables
   - Create and maintain config/metrics.yml
   - Verify zero placeholders remain in documentation

---

## Phase Validation Checklist Template

For EACH phase, the product-owner-process-steward must complete:

### Pre-Phase Validation
- [ ] Previous phase fully complete
- [ ] Previous phase git tag exists
- [ ] All prerequisite tasks done
- [ ] Team understands phase goals

### During Phase Monitoring
- [ ] Review task progress daily
- [ ] Update PHASE_N_TASKS.md checkboxes
- [ ] Flag blockers or issues
- [ ] Coordinate between agents

### Post-Phase Validation
- [ ] All deliverables present
- [ ] All tasks in PHASE_N_TASKS.md checked ✅
- [ ] Code matches documentation specifications
- [ ] Tests passing (coverage targets met)
- [ ] Git commit follows convention
- [ ] Git tag created
- [ ] Update PROJECT_PLAN.md status to ✅
- [ ] Create phase completion report (see template below)

---

## Phase Completion Report Template

**File**: `reports/PHASE_N_COMPLETION.md`

```markdown
# Phase N Completion Report

**Phase**: N - Phase Name
**Completed**: YYYY-MM-DD
**Duration**: X days (Estimated: Y days)
**Status**: ✅ Complete / ⚠️ Complete with Notes / ❌ Incomplete

---

## Deliverables Checklist

- [x] Deliverable 1 - Details
- [x] Deliverable 2 - Details
- [x] Deliverable 3 - Details

---

## Validation Results

### Documentation Alignment
- ✅ Matches docs/ARCHITECTURE.md specifications
- ✅ Follows patterns in NOTES.txt
- ✅ Environment variables aligned with README.md

### Code Quality
- ✅ Tests passing: XXX/XXX (100%)
- ✅ Coverage: XX.X% (Target: XX%)
- ✅ Linting: No issues
- ✅ No TODOs or FIXMEs in code

### Git Compliance
- ✅ Commit message: feat(area): description
- ✅ Tag created: vX.Y-milestone
- ✅ Branch merged: feature/phase-N-name

---

## Issues Encountered & Resolutions

| Issue | Resolution | Impact |
|-------|-----------|---------|
| Example issue description | How it was resolved | Timeline impact |

---

## Deviations from Plan

None / List any deviations with justification

---

## Next Phase Readiness

- [x] All tasks complete
- [x] No blocking issues
- [x] Team ready to proceed
- [x] PHASE_N+1_TASKS.md reviewed

---

## Sign-Off

✅ Phase N validated and approved for closure.

Next Phase: Phase N+1 - Next Phase Name

---
```

---

## Task Rework Protocol

When the product-owner-process-steward identifies work that needs revision:

### 1. Uncheck the Task
Update `PHASE_N_TASKS.md`:

```markdown
- [ ] Task description  ❌ REWORK NEEDED
```

### 2. Document Rework Reason
Add a note under the task:

```markdown
- [ ] Task 2.1: TodoList Model (TDD)  ❌ REWORK NEEDED

**Rework Reason** (2025-10-24):
- Validation missing: `source_id` uniqueness constraint not scoped to `deleted_at IS NULL`
- Reference: docs/ARCHITECTURE.md:134 requires unique constraint with where clause
- Assigned to: rails-expert
- Estimated rework: 30 minutes
```

### 3. Notify Responsible Agent
Tag the agent responsible for rework:

```markdown
**Action Required**: @rails-expert
- Update migration to add scoped unique constraint
- Rerun tests to verify
- Notify @product-owner-process-steward when complete
```

### 4. Re-Validate After Rework
Once rework is complete:

```markdown
- [x] Task 2.1: TodoList Model (TDD)  ✅ COMPLETE

**Rework Completed** (2025-10-24):
- Added scoped unique constraint
- Tests passing
- Validated against docs/ARCHITECTURE.md:134
- Re-approved by product-owner-process-steward
```

---

## 🧪 tdd-orchestrator - Test Quality & TDD Discipline

### Primary Responsibilities

1. **Enforce Red-Green-Refactor**
   - Write failing tests BEFORE implementation (RED)
   - Verify minimal implementation passes (GREEN)
   - Guide refactoring while maintaining green tests

2. **Test Coverage Enforcement**
   - Ensure 80%+ overall coverage
   - Ensure 90%+ coverage for services/models
   - Monitor coverage trends
   - Flag uncovered critical paths

3. **Test Quality Review**
   - Review test clarity and maintainability
   - Ensure proper test isolation
   - Verify meaningful assertions
   - Check for test smells (slow tests, brittle tests)

4. **Testing Infrastructure**
   - Setup and maintain RSpec configuration
   - Configure SimpleCov with proper thresholds
   - Create FactoryBot factories
   - Maintain WebMock stubs

---

## 🎨 ui-designer - User Experience & Design

### Primary Responsibilities

1. **Mobile-First Design**
   - Design for 320px minimum width first
   - Progressive enhancement for larger screens
   - Touch-optimized interactions (44px+ targets)

2. **Component Architecture**
   - Create reusable DaisyUI components
   - Maintain design system consistency
   - Document component usage

3. **Accessibility (WCAG 2.1 AA)**
   - Color contrast ratios (4.5:1 minimum)
   - Keyboard navigation support
   - Screen reader compatibility
   - Semantic HTML

4. **Performance**
   - Optimize asset loading
   - Implement lazy loading
   - Monitor Core Web Vitals

---

## 🛤️ rails-expert - Technical Implementation

### Primary Responsibilities

1. **Rails Best Practices**
   - Follow Rails conventions
   - Use service objects for business logic
   - Proper use of callbacks and validations
   - Database optimization

2. **Code Quality**
   - Write clean, maintainable code
   - Follow SOLID principles
   - Proper error handling
   - Logging and instrumentation

3. **Performance Optimization**
   - Eliminate N+1 queries
   - Add proper database indexes
   - Implement caching strategies
   - Profile and benchmark

4. **Security**
   - Follow security best practices
   - Use strong parameters
   - Implement CSRF protection
   - Sanitize user input

---

## 👨‍💻 senior-code-reviewer - Quality Assurance & Architecture

### Primary Responsibilities

1. **Code Review (Post-Implementation)**
   - Review all code AFTER implementation is complete
   - Check for code smells and anti-patterns
   - Verify SOLID principles adherence
   - Ensure proper separation of concerns
   - Validate error handling completeness

2. **Architecture Validation**
   - Ensure service objects follow single responsibility
   - Validate proper use of Rails patterns (callbacks, scopes, validations)
   - Check for proper abstraction layers
   - Verify dependency injection where appropriate
   - Review module/namespace organization

3. **Performance Review**
   - Identify potential N+1 queries
   - Review database index usage
   - Check for inefficient algorithms
   - Validate caching strategies
   - Review memory allocation patterns

4. **Security Review**
   - Check for SQL injection vulnerabilities
   - Verify mass assignment protection
   - Review authentication/authorization logic
   - Check for XSS vulnerabilities
   - Validate input sanitization

5. **Maintainability Assessment**
   - Evaluate code readability
   - Check for proper naming conventions
   - Verify adequate comments for complex logic
   - Review method/class length
   - Assess coupling and cohesion

6. **Rails Best Practices Enforcement**
   - Verify RESTful routing conventions
   - Check proper use of strong parameters
   - Validate ActiveRecord query optimization
   - Review background job implementations
   - Ensure proper use of Rails helpers

### When to Invoke

The senior-code-reviewer should be invoked:

- **After each major feature implementation** (service, controller, model set)
- **Before committing a phase** (comprehensive phase review)
- **When code complexity increases** (refactoring opportunities)
- **After bug fixes** (ensure fix doesn't introduce new issues)
- **During integration** (ensure components work together properly)

### Review Checklist Template

```markdown
## Code Review - [Feature/Component Name]

**Reviewer**: senior-code-reviewer
**Date**: YYYY-MM-DD
**Files Reviewed**: List of files

---

### Architecture & Design
- [ ] Single Responsibility Principle followed
- [ ] Proper separation of concerns
- [ ] Appropriate abstraction levels
- [ ] Dependencies properly managed

### Code Quality
- [ ] Naming conventions clear and consistent
- [ ] Methods are focused and concise (<20 lines)
- [ ] No code duplication (DRY principle)
- [ ] Error handling comprehensive
- [ ] Edge cases covered

### Performance
- [ ] No N+1 queries
- [ ] Proper use of indexes
- [ ] Efficient algorithms
- [ ] Caching where appropriate

### Security
- [ ] No SQL injection risks
- [ ] Proper input validation
- [ ] Strong parameters used
- [ ] XSS prevention in place

### Testing
- [ ] Tests are meaningful
- [ ] Coverage meets targets
- [ ] Test isolation maintained
- [ ] Edge cases tested

### Rails Conventions
- [ ] RESTful routes
- [ ] Proper use of callbacks
- [ ] Scopes are efficient
- [ ] Migrations are reversible

---

### Findings

#### ✅ Strengths
- List positive aspects

#### ⚠️ Recommendations
- List improvements (non-blocking)

#### ❌ Issues (Must Fix)
- List critical issues

---

### Approval Status
- [ ] Approved - No changes needed
- [ ] Approved with recommendations
- [ ] Changes required - Blocking issues found

**Signature**: senior-code-reviewer | Date
```

### Escalation to rails-expert

When critical issues are found:

```markdown
## Code Review Findings - REWORK REQUIRED

**Component**: [Name]
**Reviewed By**: senior-code-reviewer
**Date**: YYYY-MM-DD

### Critical Issues
1. **Issue**: [Description]
   - **Location**: [File:Line]
   - **Impact**: [Performance/Security/Maintainability]
   - **Recommendation**: [How to fix]
   - **Assigned to**: @rails-expert

### Action Required
- [ ] Fix critical issues
- [ ] Update tests if needed
- [ ] Request re-review from senior-code-reviewer
```

---

## Agent Coordination Workflow

### Daily Standup (Async)

Each agent updates their progress:

```markdown
## Daily Update - YYYY-MM-DD

**Agent**: agent-name
**Phase**: N - Phase Name
**Tasks Completed Today**:
- Task 1
- Task 2

**In Progress**:
- Task 3 (50% complete)

**Blockers**:
- None / Description of blocker

**Tomorrow**:
- Task 4
- Task 5
```

### Phase Transition Workflow

1. **Development Team** (rails-expert, ui-designer, tdd-orchestrator):
   - Complete all assigned tasks
   - Update checkboxes in PHASE_N_TASKS.md
   - Notify product-owner-process-steward

2. **product-owner-process-steward**:
   - Review all deliverables
   - Validate against documentation
   - Run validation checklist
   - Either:
     - ✅ Approve and create completion report
     - ❌ Identify rework needed and uncheck tasks

3. **Git Workflow**:
   - rails-expert creates final commit
   - product-owner-process-steward validates commit message
   - Tag milestone: `git tag -a vX.Y-milestone`
   - Update PROJECT_PLAN.md

4. **Handoff to Next Phase**:
   - product-owner-process-steward updates PROJECT_PLAN.md
   - Reviews PHASE_N+1_TASKS.md with team
   - Confirms readiness
   - Kicks off next phase

---

## Escalation Protocol

If agents encounter critical blockers:

1. **Document in Phase Tasks File**
   ```markdown
   ## BLOCKER - YYYY-MM-DD

   **Issue**: Description of blocking issue
   **Impact**: Cannot proceed with Task X.Y
   **Requires**: Decision from product owner / External input
   **Options**: List possible solutions
   ```

2. **Notify product-owner-process-steward**

3. **product-owner-process-steward**:
   - Evaluates impact
   - Makes decision or escalates to user
   - Documents resolution
   - Updates tasks accordingly

---

## Success Metrics

The product-owner-process-steward tracks these metrics:

| Metric | Target | Current |
|--------|--------|---------|
| Phases Complete | 9 | 0 |
| On-Time Delivery | 90%+ | - |
| Rework Rate | <10% | - |
| Test Coverage | 80%+ | - |
| Documentation Accuracy | 100% | - |
| Git Compliance | 100% | - |

---

## Continuous Improvement

After each phase, the product-owner-process-steward:

1. Reviews what went well
2. Identifies improvement opportunities
3. Updates process documentation
4. Shares learnings with team

---

This ensures quality, accountability, and successful project delivery.
