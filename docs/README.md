# Documentation

Build an Arch Linux ARM image for the Raspberry Pi 4 and manage the Pis with
Ansible: CIS-style hardening, rootless Podman, disc ripping, a Minecraft
server, NAS backups and monitoring.

This project uses the [Diataxis](https://diataxis.fr/) documentation framework.

## Quick Links

| Type | Purpose | Start Here |
|------|---------|------------|
| [Tutorials](tutorials/) | Learn by doing | For newcomers |
| [How-to Guides](how-to/) | Solve specific problems | For practitioners |
| [Reference](reference/) | Technical details | For lookup |
| [Explanation](explanation/) | Understand concepts | For deeper knowledge |

## Finding What You Need

- **New to this project?** Start with [Your First Pi](tutorials/first-pi.md)
- **Need to accomplish a task?** Check [how-to guides](how-to/)
- **Looking up a role variable or playbook?** See [reference](reference/)
- **Want to understand why?** Read [explanation](explanation/)

Role-level reference also lives next to each role, in
`ansible/roles/<role>/README.md`.

## Contributing

When adding documentation, choose the appropriate type:

1. **Tutorials**: Step-by-step lessons for beginners
2. **How-to guides**: Task-focused instructions
3. **Reference**: Factual, comprehensive descriptions
4. **Explanation**: Context and background

Keep examples generic: user `archuser`, hosts `pi1`/`pi2`, documentation
addresses (`192.0.2.0/24`) and `nas.example.lan`. Never paste real hostnames,
addresses, keys or vault contents.
