# Reference

Reference documentation is **information-oriented** technical descriptions of the machinery and how to operate it.

## Reference Pages

- [Playbooks](playbooks.md)
- [Inventory](inventory.md)
- [Roles](roles.md)
- [build-alarm-img.sh](build-image.md)

## Guidelines for Writing Reference Docs

- Structure around the **code/system structure**
- Be **consistent** in style and format
- Do nothing but **describe** (no instructions, explanations)
- Be **accurate** and up-to-date
- Include **examples** of usage
- Cross-reference related items

## Structure Suggestions

- Playbooks (targets, tags, what each changes)
- Role variables (keys, types, defaults)
- Inventory groups and where variables live
- Build script options and environment variables
- Systemd units and timers installed on the hosts

## Format Recommendations

| Element | Format |
|---------|--------|
| Command | Code block |
| Variables | Table with name, default, description |
| Return values / effects | Type and description |
| Examples | Annotated code blocks |

## Anti-patterns to Avoid

- Including how-to instructions
- Adding explanation or discussion
- Inconsistent formatting
- Outdated information
