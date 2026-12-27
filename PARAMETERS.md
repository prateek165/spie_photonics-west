# SPIE experiments | December 25 campaign

This sheet summarizes the settings used to generate the paper’s single-node and network results. The original Python files inside `source.tar.gz` define the parameters. Editing this sheet has no effect on a run.

## Memory and fidelity

| Parameter | Single node | Baseline networks | Second network model |
|---|---|---|---|
| Initial fidelity | 0.895 | 0.895 | 0.99 |
| Initial Werner visibility | 0.86 | 0.86 | 0.986667, rounded |
| Pair decay time | 6.67 ms | 6.67 ms | 50 ms |
| Minimum fidelity | 0.5, 0.8 | 0.5, 0.7 | 0.7, 0.9 |
| Age limit in threshold order | 6.32, 1.06 ms | 5.32, 1.40 ms | 23.80, 5.41 ms |
| Main memory allocation | 20 pairs including service | R1 uses 4 slots per node. R2 uses 1 per active link end. | 50 qubits per active link end |
| Memory sensitivity | 5 pairs | 2 or 4 slots per link end on selected networks | 30 qubits per link end on 9 configurations |
| Swap success probability | No swap | 0.5 | 1 |
| Heralding and correction delay | No swap | Both zero | 0.2 ms each |
| Run duration including warm-up | 20 s | 1 s | 3 s |
| Warm-up | 1 s | 0.1 s | 1 s |
| Seed prefix | 20261225 | 20261229 for the v2 campaign | 20261230 |

Use the full precision expressions in the code. For visibility threshold w = (4 Fmin − 1)/3 and pair decay time T, the single-node deadline is T ln(v₀/w). The two-link budget is B = T ln(v₀²/w). The baseline applies B separately to each input and checks fidelity after swapping. The second model checks a₁ + a₂ + 0.2 ms ≤ B before swapping and expires individual pairs at B − 0.4 ms. A delayed correction keeps the far-end slots occupied. Pending heralds use a separate ideal buffer.

## Single node

| Study | Parameters used | Source inside campaign_20261225 |
|---|---|---|
| Common setup | First-in, first-out service. Exponential service rate 1 pair/ms. Poisson or on/off arrivals with mean active/inactive durations 2/6 ms. Offered loads 0.7, 1, 1.3. Two fidelity thresholds give 12 conditions. | scripts/core_v3.py and fidelity_cc/qsim.py at the project root |
| E2 prediction | Full admission subject to capacity and expiry. Sample every 0.25 ms. Fit every 2 ms on 10 traces and evaluate every 1 ms on 20 separate traces. Horizons 0.25, 0.5, 1, 2 ms. | scripts/core_v4.py |
| E2 signals | Occupancy, oldest age, mean age, smoothed delay, marked fraction and counts of arrivals, departures, overflows and expirations. Window 2 ms, delay weight 0.1, mark at 10 pairs. | scripts/core_v4.py, SIG and signals_job |
| E3 controllers | 40 paired test traces per condition. The October input supplies 14 selected policies per condition. CoDel, RED and PIE each use 5 candidates and 3 separate tuning traces. | scripts/core_v3.py, AQM and picks |
| Matched hybrid | Occupancy, delay or oldest age. Targets 0.1, 0.2, 0.3, 0.45, 0.6, 0.8. Cutoff fractions 0.3, 0.5, 0.65, 0.8, 1. Search 90 combinations on 300 episodes per threshold. Both selected occupancy target 0.8 and cutoff 1. | scripts/core_v3.py, HG and hybrid_job |
| E4 learning | 5 independent runs per threshold, 1,015,808 steps each. Equal traffic mix, load uniform on [0.5, 1.5], service rate uniform on [0.8, 1.25] pairs/ms, 1 s episodes. Final deterministic policy evaluated on the same 40 test traces. | scripts/core_v3.py and fidelity_cc/ppo_agent.py |
| PPO settings | 12 inputs, 2 hidden layers of 64, admission probability and cutoff fraction every 0.25 ms. Reward counts useful deliveries. 4 environments, 2,048 steps each, batch 256, 10 epochs, learning rate 0.0003, discount 0.99, advantage factor 0.95, clip 0.2, entropy coefficient 0. | scripts/core_v3.py, train_job |
| E6 sensitivity | S1 fixed service, 20 slots. S2 adds a deadline check before service. S3 uses high-variance service, 20 slots. S4 uses exponential service, 5 slots. S5 uses fixed service with the check, 5 slots. 10 tuning traces and 40 test traces. PPO retrained for S1 and S2. | scripts/service_v2.py, BL and GRID |

## Network parameters

Each demand crosses two links and requires one swap. Graph size and demand path length are separate parameters.

| Network family | Size parameter in the generated topology sweep |
|---|---|
| Star | 3, 4, 8, 16, 32, 64 leaves plus a hub |
| Ring | 6, 8, 16, 32, 64 nodes |
| Tree | 7, 15, 31, 63 nodes |
| Square grid | Side lengths 3, 4, 6, 8 |
| Mesh | 8, 16, 32, 64 nodes with 3 graph instances per size |
| Dumbbell | 2, 4, 8, 16, 32 source flows |
| Parking lot | 3, 5, 8, 16 backbone links |

The two suites use different subsets and named graphs. These include the two-link chain, triangle, Abilene, NSFNET and other backbone maps. Exact graph and demand definitions are in `network_ext/nx_defs.py`, `network_ext_v2/nx2_defs.py` and `network_lit/lit_defs.py`.

- **Baseline, 306 settings.** R1 assigns each link 4 divided by the larger endpoint degree in pairs/ms. R2 supplies 2 pairs/ms per link. Use 5 selection traces and 20 test traces, increased to 40 tests for Abilene, NSFNET, STAR_H4 and DELTA_ALT. Sensitivities include decay multipliers 0.5, 2, 4, swap probabilities 0.25, 0.75, 1 and fixed service.
- **Second model, 56 configurations and 242 settings.** 40 km midpoint-source links, 100,000 attempts/s, success probability 0.4 exp(−80/44), mean supply 6.493 pairs/ms per link. Per-qubit decay time 100 ms. Compare dedicated slots with a shared pool of equal total capacity. Use 5 selection and 20 test traces. Test freshest and oldest feasible partners. The 30-slot sensitivity covers CHAIN2, DELTA_ALT, STAR_H4, RING6, TREE7, ABILENE, NX-grid-004, MESH5_LEX and NX-parking-008.
- **Storage controls.** Replacement thresholds use 0.15, 0.30 or 0.60 of the applicable age limit. Classical controllers use the mappings in the network definitions and `classical_ctrl_code/cc_ctrl.py`. No network PPO training is required.

## Reproduce

Use a fresh Linux environment with Python 3.13.11 and 3.14.5, venv, Bash, GNU coreutils, tar, procps and util-linux. The archived scripts require the fixed path `/home/prateek/spie_project`. Setup refuses an existing project. Package installation needs network access. Run from this folder.

```bash
bash reproduce.sh setup
bash reproduce.sh all
```

For one study, replace `all` with `core`, `service`, `network` or `memory`. The original launchers use up to 12 workers. New outputs go to `campaign_20261225`. Use a fresh setup for another full run.

The archive retains the exact October `controllers_test.csv` read by the controller selector and the files covered by the original integrity checks. It omits completed December runs, saved weights, old logs and paper materials. Setup verifies the archive and source checksums before installing the two pinned environments.
