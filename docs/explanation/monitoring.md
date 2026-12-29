# Monitoring

How do you find out that something on a Pi has stopped working, including
the Pi itself?

## Background

A Pi in a cupboard fails quietly. A backup that stops running, a game server
that will not start or a power cut all look the same from outside: nothing
happens. Monitoring here is designed around one idea: **silence must never
mean "all is well"**.

## Two Kinds of Signal

The setup uses two services because they answer different questions.

### ntfy: "something just broke"

ntfy delivers push notifications. Systemd units on the Pi declare
`OnFailure=ntfy-failure@%n.service`: when a backup fails, or the Minecraft
server fails and its own restarts give up, a notification with the last log
lines is sent at high priority.

This is fast and detailed, but it has a blind spot: **the Pi has to be
running to send it**. A dead Pi, a lost network or a frozen system sends
nothing.

### Healthchecks: "something should have happened and didn't"

Healthchecks.io works the other way round. The Pi sends a regular "I'm
alive" ping; Healthchecks alerts if pings *stop*. This is a dead man's
switch: it needs no working Pi to raise the alarm.

Three checks cover different failure modes:

| Check | Pinged | Alerts when |
|-------|--------|-------------|
| `heartbeat` | Every 5 minutes | The Pi is off, offline or frozen |
| `minecraft` | Every 5 minutes, only while the server is healthy | The server fails, is unhealthy, or stays down |
| `minecraft-backup` | At the start and end of each nightly backup | A backup fails, or none succeeds for a day |

## Design Decisions

### Separate "host alive" from "service healthy"

An early version made the heartbeat depend on the game server. After a
reboot, the heartbeat fired before the server had started and reported the
whole Pi as down. The heartbeat now means only that the host is alive.
Service health has its own check, which sends **no ping** while the server is
starting or deliberately stopped, rather than a failure, and alerts only if
that lasts past its grace period.

### Monitoring must not break the job

`hc-ping` always exits successfully. If Healthchecks is unreachable, the
backup still runs; a missing ping is itself what raises the alert.

### Checks are code

The checks are created and updated through the Healthchecks API by
`monitoring.yml`, from the same variables that define the timers. Periods and
grace times cannot drift between what the Pi does and what Healthchecks
expects.

## Alternatives Considered

| Alternative | Why not |
|-------------|---------|
| Only ntfy | Cannot report the Pi's own death |
| Only Healthchecks | Says *that* something stopped, with less detail about *why* |
| Self-hosted Prometheus + Alertmanager | Far more to run and secure for a few Pis, and it shares the Pis' failure modes unless hosted elsewhere |
| Email from the Pi | Needs mail credentials on every Pi, and still cannot report a dead Pi |

## Implications

- Expect an alert when you stop a service for maintenance; pause the check in
  Healthchecks first.
- Alerts reach you only through the integrations configured in the
  Healthchecks project; with none configured, checks change state silently.
- Both services are external: the ntfy topic and Healthchecks key are kept in
  the vault.

## Further Reading

- [Architecture](architecture.md)
- [Roles reference: healthchecks, ntfy](../reference/roles.md)
