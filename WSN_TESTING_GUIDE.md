# WSN (Wireless Sensor Network) Testing Guide
**Last Updated: April 12, 2026**

---

## 📋 Quick Summary

Your WSN feature is **fully implemented** with:
- ✅ 15 WSN-related files (models, services, UI screens)
- ✅ BLE discovery with real/demo modes
- ✅ Offline SOS packet creation
- ✅ Simulated mesh relay with TTL & hop counting
- ✅ Duplicate prevention
- ✅ SMS backup integration
- ✅ History storage (in-app memory)
- ✅ Debug logging on all major operations

---

## 🎯 3-Minute Quick Start

### **Test #1: See Simulated Nodes**
```
1. Run app → Dashboard
2. Tap "WSN" card (bottom right area)
3. Toggle "Demo mode" switch ON
4. Tap "Scan for nodes" button
5. Wait 12 seconds → You'll see fake nodes appear
✅ EXPECTED: 3-4 simulated nodes with fake names & RSSI values
```

### **Test #2: Send SOS with Relay**
```
1. Dashboard → Tap "SOS" card (purple)
2. In the text field below toggle, change name to your name
3. Toggle "Demo BLE" switch ON (important!)
4. Tap the BIG RED SOS button
5. Wait 3-4 seconds...
✅ EXPECTED: See status updates, then success dialog
✅ SMS app will open (don't send, close it)
✅ You'll see "SOS cycle complete" message
```

### **Test #3: View SOS History**
```
1. After SOS completes, tap OK on dialog
2. Tap "history" icon (top right)
3. View your SOS session details
✅ EXPECTED: List shows your SOS with nodes found, hops, timestamp
```

---

## 🔍 Detailed Feature Breakdown

### **Feature 1: Node Discovery (WsnNodesScreen)**

**What it does:**
- Discovers nearby BLE devices
- Shows them as "neighbor nodes"
- Each node has: name, RSSI (signal strength), connection status

**How to test:**

**Scenario A: Real BLE (requires actual BLE devices)**
```
1. Go to WSN screen
2. Toggle OFF "Demo mode"
3. Enable Bluetooth on another device nearby
4. Tap "Scan for nodes"
5. After 12 sec, real devices appear (if Bluetooth is on)
```

**Scenario B: Demo Mode (recommended for testing)**
```
1. Go to WSN screen
2. Toggle ON "Demo mode"
3. Tap "Scan for nodes"  
4. Wait ~2 seconds
✅ Fake nodes appear (sim_node_1, sim_node_2, etc.)
```

**Issues to watch for:**
- ❌ No nodes appearing? Check logs for "🔵 [WSN]" messages
- ❌ "Turn Bluetooth on" message? Enable it in device settings
- ❌ Permission denied? Allow Bluetooth & Location permissions

---

### **Feature 2: SOS Creation & Relay (EmergencyScreen)**

**What it does:**
1. **Scans BLE** to find neighbor nodes
2. **Creates SOS packet** with:
   - Unique message id
   - Sender name
   - GPS location (placeholder: Khulna)
   - TTL (time-to-live) = 5 hops
3. **Simulates relay** through neighbors:
   - Each hop: hopCount++, ttl--
   - Never sends to same neighbor twice
   - Stops when TTL=0
4. **Opens SMS backup** as fallback

**How to test:**

```
Pre-requisites:
- Be on EmergencyScreen
- Toggle "Demo BLE" ON (this is important!)
- Enter any name in text field

Step 1: Tap BIG RED SOS button
  └─ Status box shows: "Scanning Bluetooth…"

Step 2: Wait ~2-3 seconds
  └─ See updates:
     ├─ "Scan done — X node(s) found"
     ├─ "Simulating relay through neighbors…"
     └─ "Relay finished — reached Y node(s)"

Step 3: SMS app opens
  └─ Shows pre-filled message with SOS details
  └─ DON'T tap Send (don't actually send SMS)
  └─ Close the SMS app

Step 4: Success dialog appears
  └─ Shows: "SOS cycle complete"
  └─ Lists: message id, nodes found, hops made
  └─ Tap OK

✅ EXPECTED: All steps above work smoothly
```

**Status Box Content:**
- **Nodes found**: Count of BLE devices discovered (0+ in demo mode)
- **Hops made**: Number of simulated relay steps (0-5 in demo)
- **TTL left**: Time-to-live remaining (decreases each hop)
- **Last action**: Current status message

---

### **Feature 3: SOS History (WsnEmergencyHistoryScreen)**

**What it does:**
- Lists all past SOS sessions (same app session)
- Shows details for each: timestamp, nodes, hops, outcome
- Stores in RAM only (resets when app is closed)

**How to test:**

```
1. Send 2-3 SOS messages (using steps from Feature 2)
2. After each SOS completes, you're back at EmergencyScreen
3. Tap "history" icon (top right, 📜)
4. You should see list of SOS runs (newest first)
5. Tap any row to see detailed relay logs

✅ EXPECTED: 
  - Each row shows one SOS session
  - Message ID, sender name, timestamp
  - Nodes found & reached counts
  - Relay hops count
  - Each row shows SMS action (sms_outlined icon)
```

---

### **Feature 4: Relay Demo (WsnRelayDemoScreen)**

**What it does:**
- Manual step-by-step SOS relay simulation
- Good for viva/presentation
- Shows available nodes to relay to

**How to test:**

```
1. Go to WSN screen  
2. Tap app bar icon (🔵 hub icon)
3. You're on WsnRelayDemoScreen
4. Enter sender name (e.g., "Demo User")
5. Tap "Scan neighbors" button
6. See nodes list
7. Tap "Send SOS" button
8. Tap relay buttons to manually hop to nodes
9. Watch activity log grow

✅ EXPECTED:
  - Scan finds fake nodes
  - SOS packet creation shows in log
  - Manual relay buttons work
  - Log shows each hop
  - Duplicate attempts are blocked
```

---

## 🐛 Debug Logs Guide

All major operations print logs to the console. Use these to debug:

### **Blue (ℹ️ Information)**
```
🔵 [WSN] BLE Simulation mode enabled or not supported on platform
🔵 [WSN] Starting real BLE scan...
🔵 [WSN] Real BLE scan started successfully
🔵 [WSN] Refresh scan started (simulation=true)
🔵 [WSN] Demo mode: generating fake nodes
```
→ These are normal operational logs

### **Green (✅ Success)**
```
✅ [WSN] Demo scan completed - 4 nodes
✅ [WSN] Real scan completed - 2 nodes found
✅ [SOS] SOS session saved to history
```
→ Operations completed successfully

### **Orange (⚠️ Warning)**
```
⚠️ [WSN] BLE not supported on this platform
⚠️ [WSN] Bluetooth adapter is off
⚠️ [SOS] No BLE devices - skipping relay
```
→ Something unexpected but handled gracefully

### **Red (❌ Error)**
```
🔴 [WSN] Real BLE scan failed: PermissionDenied
🔴 [SOS] Error during SOS sequence: Exception
```
→ Something went wrong; check app logs

---

## ⚙️ Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    UI LAYER                                  │
├──────────────┬──────────────┬──────────────┬─────────────────┤
│ Emergency    │ WSN Nodes    │ WSN Relay    │ SOS History     │
│ Screen       │ Screen       │ Demo Screen  │ Screen          │
└──────────────┴──────────────┴──────────────┴─────────────────┘
         ↓                ↓                          ↓
┌─────────────────────────────────────────────────────────────┐
│                  SERVICES LAYER                              │
├──────────────┬──────────────┬──────────────┬─────────────────┤
│ Bluetooth    │ SOS Message  │ Offline      │ History Store   │
│ Service      │ Service      │ Relay Svc    │ & SMS Backup    │
└──────────────┴──────────────┴──────────────┴─────────────────┘
         ↓                ↓                          ↓
┌─────────────────────────────────────────────────────────────┐
│                   MODELS LAYER                               │
├──────────────┬──────────────┬──────────────┬─────────────────┤
│ WSN Device   │ SOS Packet   │ Relay Log    │ History Entry   │
│ Device List  │ Message ID   │ Hops History │ Session Data    │
└──────────────┴──────────────┴──────────────┴─────────────────┘
         ↓
┌─────────────────────────────────────────────────────────────┐
│         EXTERNAL (BLE Radio, SMS, GPS)                      │
└─────────────────────────────────────────────────────────────┘
```

---

## 📱 Files Organization

```
lib/features/wsn/
├── ui/                                  (User-facing screens)
│   ├── wsn_home_screen.dart             ← Teacher-friendly intro
│   ├── wsn_nodes_screen.dart            ← Node discovery
│   ├── wsn_relay_demo_screen.dart       ← Manual relay demo
│   └── widgets/
│       └── wsn_node_card.dart           ← Node display card
├── services/                            (Core business logic)
│   ├── bluetooth_service.dart           ← BLE scanning
│   ├── wsn_sos_message_service.dart     ← SOS packet builder
│   ├── wsn_offline_relay_service.dart   ← Relay simulator
│   ├── wsn_sos_history_store.dart       ← Session storage
│   ├── wsn_sos_backup_sms.dart          ← SMS composer
│   ├── wsn_relay_service.dart           ← Relay records
│   └── emergency_message_service.dart   ← Message factory
├── models/                              (Data classes)
│   ├── wsn_device.dart                  ← BLE device model
│   ├── wsn_sos_packet.dart              ← SOS message model
│   ├── wsn_relay_demo_log.dart          ← Log entry model
│   ├── wsn_emergency_history_entry.dart ← Session model
│   ├── sos_message.dart                 ← Simple message model
│   └── relay_log.dart                   ← Relay event model
└── controller/                          (State management)
    └── wsn_controller.dart              ← ValueNotifier controller

lib/screens/
├── emergency_screen.dart                ← Main SOS entry
└── wsn_emergency_history_screen.dart    ← History display
```

---

## 🎓 For Viva/Demo Presentation

### **Script 1: "Quick Node Discovery Demo"**
```
"Let me show you the WSN node discovery.
 I'm going to tap the WSN card here...
 [Tap WSN on dashboard]
 
 In a real scenario, each nearby phone would be a node.
 Since we don't have multiple phones, we'll use demo mode.
 [Toggle Demo mode ON]
 
 Now I'll scan...
 [Tap Scan for nodes]
 
 As you see, we found 4 neighbor nodes.
 In a real emergency, these would be actual phones
 that received our SOS and can relay it further."
```

### **Script 2: "Complete SOS Flow"**
```
"Now let's trigger a full SOS.
 [Go to SOS card]
 
 First, I enter a sender name...
 [Type name]
 
 I'll enable demo mode to simulate BLE...
 [Toggle Demo BLE]
 
 Now when I tap this red button, the app will:
 1) Scan for neighbors (find 0-4 devices)
 2) Create an SOS packet with unique ID
 3) Simulate relay through the mesh
 4) Show history
 
 [Tap SOS button]
 [Wait for completion]
 
 As you see:
 - We found 4 neighbor nodes
 - Relayed 3 hops through the mesh
 - TTL went from 5 to 2 before expiring
 - SMS opened as emergency backup
 - Session saved to history"
```

---

## 🚀 Next Steps (Optional Enhancements)

1. **Real GPS**: Replace placeholder coordinates in `WsnSosMessageService`
   - Import `location` package
   - Get actual latitude/longitude

2. **Real BLE**: Test with actual phones nearby
   - Toggle OFF demo mode
   - Enable Bluetooth on multiple devices
   - Scan discovers real neighbors

3. **Data Persistence**: Extend history beyond app session
   - Use `hive` or `sqflite` package
   - Save SOS history to local database

4. **Real SMS**: Auto-send backup SMS (not recommended for safety)
   - Warning: Could spam emergency number!
   - Keep user confirmation for safety

5. **Network Integration**: Send SOS to backend
   - HTTP request to emergency API
   - Show delivery confirmation

---

## ❓ FAQ

**Q: Why are no nodes appearing?**
- A: Make sure "Demo mode" is toggled ON. Real BLE requires actual devices.

**Q: The SOS button sends real SMS?**
- A: No, it only opens the SMS composer. User must tap "Send" manually.

**Q: How long are SOS sessions stored?**
- A: In app memory only. Closes when app is killed. (Can extend with database)

**Q: Can I test without toggling demo mode?**
- A: Yes, if you have Bluetooth-enabled devices nearby. Real BLE will try to scan.

**Q: Where does it show the nodes I'm relaying to?**
- A: In the history detail screen. Tap a session → see all relay hops.

---

## 📊 Example Test Results

**Demo Mode Test (Expected)**
```
🟢 Nodes found: 4
🟢 Hops made: 3
🟢 TTL left: 2
🟢 No errors
```

**Real BLE Test (If devices nearby)**
```
🟢 Nodes found: 1-3
🟢 Hops made: 1-2
🟢 TTL left: 3-4
🟢 No permissions errors
```

**Failure Case (Handled)**
```
⚠️ Nodes found: 0
⚠️ Hops made: 0
⚠️ TTL left: 5
✅ No crash - fallback to SMS shown
```

---

## 📞 Debug Output You Should See

When you run a complete SOS flow, check your Flutter console for:

```
🚨 [SOS] Starting SOS sequence...
🚨 [SOS] BLE scan completed
🚨 [SOS] Found 4 BLE nodes
📨 [WSN] SOS Prepared: id=sos_XXXXX | From=Your Name
🔄 [WSN] Starting auto relay through 4 nodes...
✅ [WSN] Auto relay finished: outcome=ok after 3 hops
✅ [SOS] SOS session saved to history
```

If you see errors starting with 🔴, check the message for the issue.

---

**Happy Testing! 🎉**
