# JavaScript runtime integration — design proposal v009

Status: selected resolution architecture approved at conversation checkpoint 31; detailed interfaces below are **proposed**, not implemented. Source baseline: m-os d923420a7dc2d2642f2b85304a5f1128abedc4c8; m-mk 9475f8a1785772532becd4f877f243c26ab1a2a6. No executable changes in this documentation revision.

- [Objectives, requirements and use cases](requirements.md)
- [Architecture and decisions](architecture.md)
- [Interfaces](interfaces.md)
- [Component/code design and flows](flows.md)
- [Verification and acceptance](tests.md)
- [Execution plan](execution-plan.md)

First consumer: TextEdit engine/GUI, web host, Electron app. Infrastructure is general, not TextEdit-specific. Product manuals and mk-side docs will be synchronized with implementation; these proposals are not commands available today.
