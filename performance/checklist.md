# Checklist before publishing

## World
- [ ] Streaming on (or a written reason why not), and client scripts wait for parts
- [ ] Far things have far versions or are hidden, with a gap between the two distances
- [ ] Decoration: `Anchored` on; `CanCollide`, `CanTouch`, `CanQuery`, `CastShadow` off
- [ ] Each mesh and texture uploaded once; texture sizes fit the object
- [ ] No mesh over 20,000 triangles
- [ ] Lights with shadows and particle emitters counted and needed

## Scripts
- [ ] No per-frame loop over things that are far or hidden
- [ ] Building is spread over frames; no big calculation at join
- [ ] Connections and per-player tables are cleared
- [ ] Animation, tweens and effects run on clients

## Network
- [ ] Nothing sent every frame
- [ ] Unreliable payloads under 1,000 bytes
- [ ] The server checks and rate-limits every remote

## Devices
- [ ] A "simple graphics" switch that changes nothing about the rules
- [ ] Tried on a **real** cheap phone: join, busiest place, 20 minutes of play
- [ ] Memory the same after ten rounds as after two
- [ ] After release: looked at the performance dashboard
