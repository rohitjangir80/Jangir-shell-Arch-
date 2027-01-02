pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common.widgets

GridLayout {
    id: sys
    columns: 3; rowSpacing: 12; columnSpacing: 12
    property var stats: ({})
    property bool pollGpu: false
    property string gpuReading: ""
    Process {
        id: gpu
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total", "--format=csv,noheader,nounits"]
        stdout: SplitParser {
            onRead: data => {
                const fields = data.split(",").map(v => v.trim())
                if (fields.length === 4) sys.gpuReading = "Load    "+fields[0]+"%     "+fields[1]+"°C\nMemory    "+fields[2]+" / "+fields[3]+" MiB"
            }
        }
        onExited: code => { if (code !== 0) sys.gpuReading = "GPU reading unavailable" }
    }
    Timer {
        running: sys.visible && sys.pollGpu
        interval: 2500; repeat: true; triggeredOnStart: true
        onTriggered: if (!gpu.running) gpu.running = true
    }
    property var heat: []
    property var traffic: []
    readonly property var palette: ["#eea99b","#e5c68e","#70d6bf"]
    function percent(v) { return Math.round(v*100) + "%" }
    function gb(v) { return ResourceUsage.kbToGbString(v) }
    Process {
        running: sys.visible
        command: ["python3",Quickshell.shellPath("scripts/ember_stats.py")]
        stdout: SplitParser {
            onRead: data => {
                sys.stats = JSON.parse(data)
                sys.heat = sys.heat.slice(-59).concat(ResourceUsage.cpuTemp/100)
                sys.traffic = sys.traffic.slice(-59).concat(Math.min(1,Math.log10(1+sys.stats.rate[0])/5))
            }
        }
    }
    component Box: Rectangle {
        id: box
        required property string heading
        property string value: ""
        property string details: ""
        property color tint: sys.palette[0]
        property var samples: []
        Layout.fillWidth: true; Layout.fillHeight: true
        Layout.preferredWidth: 300; Layout.preferredHeight: 200
        radius: 18; color: "#ce2c2325"; border.color: "#18ffdfc8"; clip: true
        RowLayout {
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 15 }
            Text { text: box.heading; color: "#ffefe5"; font.bold: true; font.pixelSize: 16; Layout.fillWidth: true; elide: Text.ElideRight }
            Text { text: box.value; color: box.tint; font.bold: true; font.pixelSize: 20 }
        }
        Text {
            x: 16; y: 50; width: parent.width-32; height: parent.height - 56 - (chart.visible ? chart.height : 0)
            text: box.details; textFormat: Text.PlainText; color: "#e1c6be"; wrapMode: Text.Wrap
            font.pixelSize: sys.height < 640 ? 12 : 14; lineHeight: 1.3; elide: Text.ElideRight
        }
        Canvas {
            id: chart
            x: 14; y: parent.height-height-12; width: parent.width-28; height: parent.height*0.24
            visible: box.samples.length > 0
            property var values: box.samples
            onValuesChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                ctx.beginPath()
                for(let i=0;i<values.length;i++){
                    const x = width*(60-values.length+i)/59, y = height-2-Math.min(1,values[i])*(height-4)
                    if (i===0) ctx.moveTo(x,y)
                    else ctx.lineTo(x,y)
                }
                ctx.strokeStyle = box.tint; ctx.lineWidth = 2; ctx.stroke()
                ctx.lineTo(width,height); ctx.lineTo(width*(60-values.length)/59,height)
                ctx.fillStyle = Qt.alpha(box.tint,0.12); ctx.fill()
            }
        }
    }
    Box {
        heading: "CPU"; value: sys.percent(ResourceUsage.cpuUsage)
        details: SystemInfo.cpu + "\nThreads    " + (sys.stats.cores?.length ?? "…") + "\nProcesses    " + (sys.stats.count ?? "…")
        samples: ResourceUsage.cpuUsageHistory
    }
    Box {
        heading: "Memory"; tint: sys.palette[1]; value: sys.percent(ResourceUsage.memoryUsedPercentage)
        details: "Used    " + sys.gb(ResourceUsage.memoryUsed) + " / " + sys.gb(ResourceUsage.memoryTotal) + "\nAvailable    " + sys.gb(ResourceUsage.memoryFree) + "\nSwap    " + sys.gb(ResourceUsage.swapUsed)
        samples: ResourceUsage.memoryUsageHistory
    }
    Box {
        heading: "Temperature"; tint: sys.palette[1]; value: ResourceUsage.cpuTemp ? Math.round(ResourceUsage.cpuTemp)+"°C" : "—"
        details: "CPU package\nPeak this minute    " + (sys.heat.length ? Math.round(Math.max(...sys.heat)*100)+"°C" : "—")
        samples: sys.heat
    }
    Box {
        heading: "Cores"
        GridLayout {
            anchors.fill: parent; anchors.margins: 14; anchors.topMargin: 48
            columns: Math.max(4, Math.ceil(Math.sqrt(sys.stats.cores?.length || 1)))
            Repeater {
                model: sys.stats.cores ?? []
                Rectangle {
                    required property int modelData
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 6
                    color: Qt.alpha("#eeaa99",0.1+modelData/180)
                    Text { anchors.centerIn: parent; text: parent.modelData+"%"; font.pixelSize: 11; color: "#ffecea" }
                }
            }
        }
    }
    Box {
        heading: "Network"; tint: sys.palette[2]
        details: (Network.networkName || "No Wi-Fi") + "    " + Network.networkStrength + "%\n↓  " + (sys.stats.rate?.[0] ?? 0).toFixed(1)+" KiB/s     ↑  " + (sys.stats.rate?.[1] ?? 0).toFixed(1)+" KiB/s"
        samples: sys.traffic
    }
    Box {
        heading: "GPU"
        details: (SystemInfo.gpu || "No GPU information available") + (gpuToggle.visible ? "\n\n" + (sys.pollGpu ? sys.gpuReading || "Reading…" : "Live polling can keep the NVIDIA GPU awake.") : "")
        Rectangle {
            id: gpuToggle
            visible: /nvidia|geforce/i.test(SystemInfo.gpu)
            anchors { top: parent.top; right: parent.right; margins: 14 }
            width: 44; height: 23; radius: 12; color: sys.pollGpu ? "#6bd7bd" : "#48ffffff"
            Rectangle {
                x: sys.pollGpu ? 24 : 3; y: 3; width: 17; height: 17; radius: 9
                color: sys.pollGpu ? "#142323" : "#ffebe5"
                Behavior on x { NumberAnimation { duration: 130 } }
            }
            Accessible.name: "Live GPU monitoring"
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: sys.pollGpu = !sys.pollGpu }
        }
    }
    Box {
        Layout.columnSpan: 2; Layout.preferredWidth: 612; heading: "Top processes"; value: "CPU"
        ColumnLayout {
            anchors.fill: parent; anchors.margins: 14; anchors.topMargin: 48; spacing: 3
            Repeater {
                model: sys.stats.top ?? []
                RowLayout {
                    id: processRow
                    required property var modelData
                    required property int index
                    Text { Layout.preferredWidth: 140; text: processRow.modelData[0]; textFormat: Text.PlainText; elide: Text.ElideRight; color: "#fde9de"; font.pixelSize: 12 }
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 6; radius: 3; color: "#24ffffff"
                        Rectangle { height: 6; width: parent.width*Math.min(1,processRow.modelData[1]/100); radius: 3; color: sys.palette[processRow.index%3] }
                    }
                    Text { text: processRow.modelData[1].toFixed(1)+"%"; color: "#ffdcbe"; font.pixelSize: 12 }
                }
            }
        }
    }
    Box {
        heading: SystemInfo.hostname || "System"
        details: SystemInfo.distroName + "\nKernel    " + SystemInfo.kernelVersion + "\nUptime    " + (sys.stats.uptime ?? "…") + "\nDisk    " + sys.gb(ResourceUsage.diskUsed) + " / " + sys.gb(ResourceUsage.diskTotal) + (Battery.available ? "\nBattery    " + sys.percent(Battery.percentage) : "")
    }
}
