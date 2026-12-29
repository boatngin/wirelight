# Changelog

## [0.7.0](https://github.com/boatngin/wirelight/compare/v0.6.0...v0.7.0) (2026-12-29)


### Features

* **app:** redesign the dashboard around an Overview page ([#88](https://github.com/boatngin/wirelight/issues/88)) ([6bed079](https://github.com/boatngin/wirelight/commit/6bed0796416315c9d0dc14a1a30f898983be6964))


### Bug Fixes

* **installer:** make wgbarctl work on Intel Macs ([#89](https://github.com/boatngin/wirelight/issues/89)) ([7336480](https://github.com/boatngin/wirelight/commit/7336480ab8ff75aa6907224ec1a92457117ec026))

## [0.6.0](https://github.com/boatngin/wirelight/compare/v0.5.0...v0.6.0) (2026-12-26)


### Features

* **cli:** add wgbarctl help and --version ([#78](https://github.com/boatngin/wirelight/issues/78)) ([08d1a08](https://github.com/boatngin/wirelight/commit/08d1a08ee5b1a678c1c7cecbff9fb4c07f66ba61))
* **site:** follow the system light and dark theme ([#86](https://github.com/boatngin/wirelight/issues/86)) ([fb84f84](https://github.com/boatngin/wirelight/commit/fb84f846a97be84b72638375e0d33c40660df4f6)), refs [#72](https://github.com/boatngin/wirelight/issues/72)


### Bug Fixes

* helper fd leak ("cannot identify the calling process") and menu window not shrinking ([#85](https://github.com/boatngin/wirelight/issues/85)) ([247dbd2](https://github.com/boatngin/wirelight/commit/247dbd22f1619523f9f242d3c4b2accd94725e8e))
* **installer:** remove the zsh completion on uninstall ([#77](https://github.com/boatngin/wirelight/issues/77)) ([dcd155a](https://github.com/boatngin/wirelight/commit/dcd155a7614aa064fbde5655b5acfac1d095521b))

## [0.5.0](https://github.com/boatngin/wirelight/compare/v0.4.2...v0.5.0) (2026-12-12)


### Features

* **app:** add tunnel search ([#65](https://github.com/boatngin/wirelight/issues/65)) ([2a70b3f](https://github.com/boatngin/wirelight/commit/2a70b3f95d274b211223c6238c543168a73d1f19))
* **cli:** add wgbarctl lint command ([#64](https://github.com/boatngin/wirelight/issues/64)) ([c94589c](https://github.com/boatngin/wirelight/commit/c94589cc96cc83b3bdf73a8b9d45ce9ba95db393))


### Bug Fixes

* **installer:** stop grep -q from racing pipefail in uninstall ([#73](https://github.com/boatngin/wirelight/issues/73)) ([706f10e](https://github.com/boatngin/wirelight/commit/706f10ec638c0e2aa1ccb58716287d13049f8f73))

## [0.4.2](https://github.com/boatngin/wirelight/compare/v0.4.1...v0.4.2) (2026-12-05)


### Bug Fixes

* **installer:** start the helper reliably and let ad-hoc builds load Sparkle ([#62](https://github.com/boatngin/wirelight/issues/62)) ([2488bbd](https://github.com/boatngin/wirelight/commit/2488bbd65729d02aa91ca569e5370a9e94257d90)), closes [#61](https://github.com/boatngin/wirelight/issues/61)

## [0.4.1](https://github.com/boatngin/wirelight/compare/v0.4.0...v0.4.1) (2026-11-27)


### Bug Fixes

* **helper:** learned-routes permission case and partial-failure save ([#53](https://github.com/boatngin/wirelight/issues/53)) ([03546b4](https://github.com/boatngin/wirelight/commit/03546b4910110546bdf3b9643dc73d1551df5805))

## [0.4.0](https://github.com/boatngin/wirelight/compare/v0.3.0...v0.4.0) (2026-11-22)


### Features

* learned routes, routing-loop guard, and release-please ([#50](https://github.com/boatngin/wirelight/issues/50)) ([74b98ae](https://github.com/boatngin/wirelight/commit/74b98ae74c7ac3784ee6d95ce0059705ac6ea73b))
* **site:** always-dark theme with a scrolling Wirelight background ([#49](https://github.com/boatngin/wirelight/issues/49)) ([7e93781](https://github.com/boatngin/wirelight/commit/7e93781e180e5624860acbefb7328e034205bbe0))


### Bug Fixes

* **ci:** install Go for releases, fix Welcome inputs ([#48](https://github.com/boatngin/wirelight/issues/48)) ([d12665b](https://github.com/boatngin/wirelight/commit/d12665ba9adc7203b788731b5d9f8c0e2bf30f29))
