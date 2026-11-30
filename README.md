
AutoBench -- Automated PC Benchmarking & Thermal Monitoring

AutoBench is a Windows-based automated benchmarking and hardware
stress-testing utility designed to evaluate PC performance, monitor CPU
temperatures in real time, and help prevent potential thermal damage
during intensive workloads.

Built using Windows Batch scripting and PowerShell, AutoBench
coordinates multiple benchmarking tools into a single automated testing
sequence. It includes background CPU temperature monitoring, thermal
threshold detection, emergency benchmark termination, and automated
cleanup.

The goal is to simplify PC stability testing and hardware validation
while adding a thermal safety mechanism.
🚀 Key Features
1. Automated Benchmarking Sequence

AutoBench launches and coordinates multiple benchmarking and
stress-testing applications in a predefined sequence.

    Cinebench 2024: Runs a 10-minute multi-core CPU rendering test
    to evaluate sustained processor performance and thermal behavior.
    FurMark 2: Runs a GPU stress/benchmark test at 1920 × 1080
    resolution for 210 seconds.
    Prime95: Initiates a CPU torture test to evaluate processor
    stability under sustained computational workloads.

2. Real-Time CPU Temperature Monitoring

Uses the OpenHardwareMonitor library to retrieve CPU temperature sensor
readings through PowerShell.

    Continuously monitors available CPU temperature sensors.
    Matches common Intel and AMD sensor names, including Package, Core,
    Tctl, and CPU.
    Updates readings every 2 seconds.
    Tracks and displays the highest recorded CPU temperature.

3. Thermal Protection

A configurable thermal threshold is used to trigger an emergency
response when the monitored CPU temperature reaches the configured
limit.

Default threshold: 100°C

When the threshold is reached, the monitoring script:

    Displays an overheating warning.
    Changes the console color to indicate a critical condition.
    Produces an audible warning.
    Creates an emergency abort signal.
    Attempts to terminate Cinebench, FurMark, and Prime95.
    Signals the main script not to proceed to the next benchmark stage.

4. HWMonitor Window Management

The script detects the HWMonitor application window and adjusts its
position and dimensions.

    Resizes the window to approximately 33% of the primary screen width.
    Positions it along the right side of the display.
    Keeps the window on top of other applications.

5. Inter-Process Communication (IPC)

Temporary lock files coordinate communication between the main Batch
script and the background PowerShell temperature-monitoring process.

File Purpose

autobench_run.lock Keeps the background
temperature-monitoring loop
running.
autobench_abort.lock Signals that a thermal emergency
has occurred.
6. Automated Cleanup

After the benchmark sequence completes or is aborted, the script:

    Removes the monitoring lock file to signal the background process to
    stop.
    Removes the emergency abort file.
    Offers the option to run an external script to restart the system
    into BIOS.

🛠️ Technologies & Tools

Technology / Tool Purpose

Windows Batch (.bat) Main automation and benchmark
orchestration

PowerShell Background temperature monitoring

C# / Windows API Window positioning and resizing

OpenHardwareMonitor CPU temperature sensor access

HWMonitor Hardware sensor visualization

Cinebench 2024 CPU performance benchmarking

FurMark 2 GPU stress testing

Prime95 CPU stability testing
Windows temporary files Communication between foreground
and background processes
⚙️ Benchmarking Workflow

AutoBench follows this sequence:

    Administrator verification -- Checks whether the script is
    running with administrator privileges.
    Monitoring initialization -- Generates and launches a PowerShell
    monitoring script in the background.
    HWMonitor launch -- Starts HWMonitor and attempts to position
    its window.
    CPU benchmarking -- Runs Cinebench 2024 Multi-Core for 10
    minutes.
    Thermal checkpoint -- Checks whether the background monitor
    created an emergency abort signal.
    GPU stress testing -- Runs FurMark 2 at 1920 × 1080 for 210
    seconds.
    Thermal checkpoint -- Checks for an emergency abort signal
    again.
    CPU stability testing -- Launches the Prime95 torture test.
    Cleanup -- Removes temporary monitoring and abort files.
    BIOS restart option -- Offers to run the configured external
    BIOS restart script.

Note: The PowerShell temperature monitor runs independently while
the benchmark sequence is active. If the configured threshold is
reached, it attempts to terminate the named benchmark processes and
writes an abort signal for the main script.
📋 Requirements

Before running AutoBench, make sure you have:

    Windows 10 or Windows 11.
    Administrator privileges.
    OpenHardwareMonitor library (OpenHardwareMonitorLib.dll).
    HWMonitor.
    Cinebench 2024.
    FurMark 2.
    Prime95.
    CPU temperature sensors supported by the installed
    OpenHardwareMonitor library.

Directory Configuration

Update the executable and library paths near the beginning of the Batch
script to match your system:
set "HWMonitorPath=Q:\002. Bench\hwmonitor_1.58\HWMonitor_x64.exe"
set "CinebenchPath=Q:\002. Bench\Cinebench2024_win_x86_64\Cinebench.exe"
set "FurmarkPath=Q:\002. Bench\FurMark_2.8.2.0\FurMark_win64\furmark.exe"
set "Prime95Path=Q:\002. Bench\NEW prime\prime95.exe"
set "CLEANUP_PATH=Q:\restarttoBIOS.bat"

set "OHM_DLL_PATH=E:\OpenHardwareMonitor\OpenHardwareMonitorLib.dll"
set "THRESHOLD_TEMP=100"

Ensure every configured path points to the correct file. The BIOS
restart script is optional unless you intend to use that feature.
▶️ How to Run

    Clone or download this repository.
    Install the required benchmarking and monitoring applications.
    Update the executable and DLL paths in the Batch script.
    Configure the CPU temperature threshold for your hardware.
    Right-click the Batch file.
    Select Run as administrator.
    Allow AutoBench to run the benchmark sequence.

🌡️ Thermal Safety Considerations

AutoBench includes a basic thermal monitoring and emergency
process-termination mechanism. It is not a guarantee against hardware
damage.

    The default 100°C threshold may be too high for some processors. Set
    a limit based on your CPU manufacturer's specifications.
    OpenHardwareMonitor sensor compatibility varies across hardware
    generations.
    The current script monitors CPU temperatures only. It does not
    implement GPU temperature monitoring or GPU thermal shutdown.
    Prime95 is launched with -t and has no time limit configured in
    the current script. It may continue running until manually stopped
    or the process is terminated.
    The main Batch script checks for the abort signal between benchmark
    stages. The background monitor can attempt to terminate the named
    benchmark processes as soon as it detects overheating.
    Forced process termination does not guarantee that hardware
    temperatures immediately return to safe levels.
    An unexpected system crash or forced shutdown may leave temporary
    files behind.

Always supervise stress tests, use adequate cooling, and follow the
operating limits specified by your hardware manufacturers.
