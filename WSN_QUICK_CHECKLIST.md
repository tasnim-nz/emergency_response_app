# WSN Features - Quick Checklist ✅

## Before Testing
- [ ] Pubspec.yaml has all dependencies (flutter_blue_plus, permission_handler, url_launcher, location)
- [ ] No compile errors: `flutter pub get`
- [ ] App runs: `flutter run`

## Feature 1: Node Discovery
- [ ] Open app → Dashboard
- [ ] Tap "WSN" card
- [ ] Toggle "Demo mode" ON
- [ ] Tap "Scan for nodes"
- [ ] After ~2 sec, see 3-4 nodes with names
- [ ] Tap a node to select it
- [ ] Node card highlights (selected state)

## Feature 2: SOS with Relay  
- [ ] Dashboard → Tap "SOS" card
- [ ] Enter name in text field
- [ ] Toggle "Demo BLE" ON (important!)
- [ ] Tap BIG RED SOS button
- [ ] See status updates in real-time
- [ ] SMS app opens automatically
- [ ] Close SMS without sending
- [ ] Success dialog appears with details
- [ ] Dialog shows: nodes found, hops made, TTL remaining

## Feature 3: SOS History
- [ ] After completing SOS, tap OK
- [ ] Tap "history" icon (📜) at top right
- [ ] See list of past SOS sessions
- [ ] Each row shows: message ID, sender, timestamp, nodes
- [ ] Tap a row → see detailed relay logs
- [ ] Close modal and return to SOS screen

## Feature 4: Manual Relay Demo
- [ ] From WSN nodes screen, tap hub icon (🔵)
- [ ] You're now on WsnRelayDemoScreen
- [ ] Enter sender name
- [ ] Tap "Scan neighbors"
- [ ] See nodes list below
- [ ] Tap "Send SOS"
- [ ] See activity log show message created
- [ ] Tap "Relay" buttons (if available)
- [ ] Watch log entries for each relay hop
- [ ] Try relaying to same node twice → see "duplicate" log entry

## Expected Logs in Console

### Success Indicators (🟢 Green)
- `🔵 [WSN] Demo mode: generating fake nodes`
- `✅ [WSN] Demo scan completed - 4 nodes`
- `📨 [WSN] SOS Prepared: id=sos_XXXXX`
- `✅ [WSN] Auto relay finished: outcome=ok`
- `✅ [SOS] SOS session saved to history`

### Warning Indicators (🟡 Yellow)
- `⚠️ [WSN] BLE not supported on this platform`
- `⚠️ [WSN] Bluetooth adapter is off`
- `⚠️ [SOS] No BLE devices - skipping relay`

### Error Indicators (🔴 Red)
- `🔴 [WSN] Real BLE scan failed`
- `🔴 [SOS] Error during SOS sequence`
- If you see these, check permissions or Bluetooth settings

## Real BLE Testing (Optional)
- [ ] Have 2+ devices with Bluetooth enabled
- [ ] WSN screen: toggle "Demo mode" OFF
- [ ] Tap "Scan for nodes"
- [ ] Wait 12 seconds
- [ ] Real devices should appear
- [ ] Names show actual device names from Bluetooth

## Debugging Checklist

If nothing shows:
- [ ] Check Flutter console for error messages (🔴)
- [ ] Verify "Demo mode" toggle is ON (for simulator testing)
- [ ] Check app permissions in device settings
- [ ] Verify Bluetooth is enabled in device settings
- [ ] Try closing and reopening the app

If SOS doesn't complete:
- [ ] Check that "Demo BLE" toggle is ON
- [ ] Look for error message in status box
- [ ] Check console for 🔴 error logs
- [ ] Verify SMS app isn't blocked from opening

If History shows nothing:
- [ ] Complete at least one SOS first
- [ ] History is stored in RAM only (resets when app closes)
- [ ] Try sending another SOS, then check history again

## Metrics to Monitor

**Node Discovery:**
- ✅ Should show 3-4 fake nodes in demo mode
- ✅ Real BLE should find 0-2 devices if nearby
- ✅ RSSI values should be reasonable (-40 to -90 dBm)

**SOS Relay:**
- ✅ Hops should be 0-5 (limited by TTL=5)
- ✅ TTL should decrease each hop
- ✅ Duplicate prevention should block repeated relays to same node

**Performance:**
- ✅ Node scan completes in ~12 seconds
- ✅ SOS flow completes in ~3-4 seconds
- ✅ No crashes or ANRs (Application Not Responding)
- ✅ Console logs are printed for debugging

---

**Last Updated: April 12, 2026**
