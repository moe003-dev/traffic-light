# Digital Traffic Light Controller

A Verilog project that controls the traffic lights at a two-road intersection.

**OHN Paired GitHub Assignment**

**Authors:** `<Student A name>` (@github-handle-A) and `<Student B name>` (@github-handle-B)

---

## 1. About the Project

This project is about designing a digital traffic light system for two roads that cross each other: Road A and Road B.

The controller makes sure that the lights change in the correct order and that the two roads are never given a green light at the same time.

The main goals of the project are to:

- Understand how a Finite State Machine (FSM), a clock, and a counter can be used to control a system.
- Design the traffic light sequence using a Moore FSM.
- Use a counter to determine how long each light stays on.
- Test the design with a testbench to check that it works as expected.
- Work as a team using GitHub features such as Issues, branches, Pull Requests, and code reviews.

## 2. What the Traffic Light System Must Do

The controller is designed to meet these requirements:

| No. | Requirement | How the project handles it |
|---|---|---|
| 1 | Control two roads, Road A and Road B | The design has separate outputs for both roads. |
| 2 | Provide red, yellow, and green lights for each road | There are six output signals: three for each road. |
| 3 | Never allow both roads to have green lights at the same time | The controller only produces the four permitted light combinations, and the testbench checks this. |
| 4 | Change lights in the order green, yellow, then red | Each road follows the required sequence before the other road gets its turn. |
| 5 | Keep the other road at red while one road has green | The light combinations are designed to enforce this rule. |
| 6 | Keep running continuously | After the final stage, the controller starts the sequence again. |
| 7 | Use a Finite State Machine (FSM) | The controller is built as a three-part Moore FSM. |
| 8 | Use a clock and counter to control the timing | A counter measures the time spent in each stage and signals when it is time to change. |

## 3. How the Controller Works

The controller uses a **Finite State Machine (FSM)**. An FSM is a way of designing a system that moves through a fixed set of stages. At any moment, the system is in one stage, and it moves to the next stage when a particular condition is met.

For this project, the four stages represent the four permitted combinations of traffic lights.

The design uses a **Moore FSM**. This means that the lights are determined by the controller's current stage. As a result, changes to the lights happen when the controller changes stage, rather than directly in response to changes in an input.

The controller also uses a clock and a counter:

- The **clock** provides regular timing pulses for the controller.
- The **counter** counts those pulses to measure how long the current stage has lasted.
- When the required time has passed, the controller moves to the next stage and the counter starts again.

## 4. How the Design Was Developed

The design was created in the following steps:

1. Identify the required traffic light sequence and the four different light combinations.
2. Draw the state diagram and prepare the state and transition tables. These are available in the `docs/` folder.
3. Decide how long each stage should last and use the clock counter to measure that time.
4. Write the Verilog design in three main parts:
   - A section that stores the current stage and manages the counter.
   - A section that decides which stage comes next.
   - A section that controls the six traffic light outputs.
5. Write a testbench to run the controller through its stages and check its behaviour.

## 5. Traffic Light Stages and Sequence

The diagram below shows how the controller moves from one stage to the next.

![State diagram](docs/state_diagram.png)

The sequence is:

| Stage | Road A | Road B | Time | What happens next |
|---|---|---|---:|---|
| S1 — `S_A_GREEN` | Green | Red | 10 seconds | Road A changes to yellow. |
| S2 — `S_A_YELLOW` | Yellow | Red | 3 seconds | Road A changes to red and Road B gets green. |
| S3 — `S_B_GREEN` | Red | Green | 10 seconds | Road B changes to yellow. |
| S4 — `S_B_YELLOW` | Red | Yellow | 3 seconds | Road B changes to red and the sequence starts again at S1. |

This means Road A and Road B take turns. A road gets a green light, then a yellow light, while the other road remains red. The same process then happens for the other road.

## 6. How the Timing Works

The controller measures time by counting clock pulses.

The number of clock pulses needed for a stage is calculated as:

**Number of clock cycles = Time in seconds × Clock frequency**

For example, with a 50 MHz clock:

- A 10-second green stage requires 500,000,000 clock cycles.
- A 3-second yellow stage requires 150,000,000 clock cycles.

The counter starts at 0 and counts up to the required final value. When it reaches the last cycle, it signals that the time for the current stage is over. The controller then moves to the next stage and resets the counter to 0.

For simulation, the testbench sets `CLK_FREQ_HZ` to `10`. This makes one simulated second equal to 10 clock cycles, so the test can run much faster than it would with a real 50 MHz clock.

## 7. Project Files

The project is organised into the following files and folders:

| File or folder | What it contains |
|---|---|
| `src/traffic_light_controller.v` | The main traffic light design. It contains the FSM and timer. The timing can be adjusted using `CLK_FREQ_HZ`, `GREEN_SEC`, and `YELLOW_SEC`. |
| `tb/tb_traffic_light_controller.v` | The testbench used to check whether the traffic light controller works correctly. |
| `docs/` | Project diagrams, simulation waveforms, and the technical report. |

### Inputs and outputs

The controller receives two input signals:

- `clk` — the clock signal that keeps the controller's timing in step.
- `rst` — the reset signal. When it is set high, the controller returns to its starting stage. Reset is synchronous, meaning it takes effect on a clock edge.

It provides six output signals:

- `a_red`, `a_yellow`, and `a_green` — control the red, yellow, and green lights on Road A.
- `b_red`, `b_yellow`, and `b_green` — control the red, yellow, and green lights on Road B.

## 8. How to Run the Simulation

The project can be tested online using EDA Playground or locally using Icarus Verilog and GTKWave.

### Option 1: EDA Playground

1. Open [EDA Playground](https://www.edaplayground.com/).
2. Set the language to **Verilog**.
3. Select **Icarus Verilog** as the simulator.
4. Enable **Open EPWave after run** if you want to view the waveform.
5. Paste the testbench into the left editor and the main design into the right editor.
6. Click **Run** to start the simulation.

### Option 2: Run it on your computer

Make sure Icarus Verilog and GTKWave are installed. Open a terminal in the project folder and run these commands:

```bash
iverilog -o sim src/traffic_light_controller.v tb/tb_traffic_light_controller.v
vvp sim
gtkwave dump.vcd
```

The commands do the following:

1. `iverilog` compiles the traffic light design and its testbench into a simulation program named `sim`.
2. `vvp sim` runs the simulation.
3. `gtkwave dump.vcd` opens the waveform file so you can inspect how the signals changed during the simulation.

### Simulation results

The expected final message is:

```text
*** SIMULATION PASSED: 0 errors ***
```

The testbench checks that:

- The controller starts in the correct stage after reset.
- The stages happen in the correct order.
- Each stage lasts for the expected number of clock cycles.
- Both roads are never green at the same time.
- A green light does not change directly to red; it changes to yellow first.
- The sequence returns to its starting stage.
- Reset works even when the controller is already partway through the sequence.

The waveform below provides a visual view of the simulation signals.

![Waveform](docs/waveform_full.png)

## 9. Challenges and How They Were Handled

Some of the main design and testing challenges were:

- **Long simulation times:** Simulating 10 seconds with a 50 MHz clock would require a very large number of clock cycles. The design therefore allows the clock frequency to be changed, and a much lower value is used during simulation.
- **Counter timing errors:** A counter can accidentally count one cycle too many or too few. The design counts from `0` to `N-1`, and the testbench checks the expected number of cycles.
- **Testbench timing conflicts:** The testbench checks the outputs on the falling edge of the clock to avoid checking them at the same moment that the design updates them.
- **Unwanted latch behaviour:** The combinational sections include default assignments so that the design does not unintentionally create latches.

**Team note:** Add any other challenges the team actually encountered and explain how they were resolved.

## 10. References and Learning Resources

The following resources were used or are relevant to the concepts and tools in this project:

- [HDLBits](https://hdlbits.01xz.net/wiki/Main_Page) — Verilog practice exercises.
- [EDA Playground](https://www.edaplayground.com/) — An online environment for writing and simulating HDL designs.
- [Nandland](https://nandland.com/) — Learning materials on digital logic and FPGA development.
- IEEE Std 1364-2005, *Verilog Hardware Description Language*.
- Harris & Harris, *Digital Design and Computer Architecture*.
- [Markdown Guide](https://www.markdownguide.org/) — A guide to writing and formatting README files.

## 11. Team Contributions

The team's work can be reviewed through the project's GitHub Issues, Pull Requests, and commit history.

- **Student A:** Add the tasks and contributions completed by Student A.
- **Student B:** Add the tasks and contributions completed by Student B.

Update this section with the actual contributions of each team member before submitting the project.
