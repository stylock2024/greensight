import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {

  final DatabaseReference _dbRef = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: "https://dummyrefresher-default-rtdb.asia-southeast1.firebasedatabase.app",
  ).ref();

  //Variable block ---------------------------
  String tempValue = '0';
  String humValue = '0';
  String moistValue = '0';
  String lightValue = '0';

  // ==== Actuator states ====
  bool _fertilizerOn = false;
  bool _waterPumpAOn = false;
  bool _waterPumpBOn = false;

  //Function block ---------------------------

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _readSensor();
    _readActuator();
  }

  //Read data from firebase
  void _readSensor(){
    _dbRef.child('GreenSight/Sensor/temp').onValue.listen(
            (event){
          final Object? tempData = event.snapshot.value;
          setState(() {
            tempValue = tempData.toString();
          });
        }
    );

    _dbRef.child('GreenSight/Sensor/hum').onValue.listen(
            (event){
          final Object? humData = event.snapshot.value;
          setState(() {
            humValue = humData.toString();
          });
        }
    );

    _dbRef.child('GreenSight/Sensor/moist').onValue.listen(
            (event){
          final Object? moistData = event.snapshot.value;
          setState(() {
            moistValue = moistData.toString();
          });
        }
    );

    _dbRef.child('GreenSight/Sensor/light').onValue.listen(
            (event){
          final Object? lightData = event.snapshot.value;
          setState(() {
            lightValue = lightData.toString();
          });
        }
    );
  }

  void _readActuator(){

    _dbRef.child('GreenSight/Actuator/pumpA').onValue.listen((event) {
      setState(() {
        _waterPumpAOn = event.snapshot.value as bool? ?? false;
      });
    });

    _dbRef.child('GreenSight/Actuator/pumpB').onValue.listen((event) {
      setState(() {
        _waterPumpBOn = event.snapshot.value as bool? ?? false;
      });
    });

    _dbRef.child('GreenSight/Actuator/pumpFert').onValue.listen((event) {
      setState(() {
        _fertilizerOn = event.snapshot.value as bool? ?? false;
      });
    });
  }

  void _updatePumpA(bool value) {
    _dbRef.child('GreenSight/Actuator/pumpA').set(value);
    setState(() {
      _waterPumpAOn = value;
    });
  }

  void _updatePumpB(bool value) {
    _dbRef.child('GreenSight/Actuator/pumpB').set(value);
    setState(() {
      _waterPumpBOn = value;
    });
  }

  void _updateFert(bool value) {
    _dbRef.child('GreenSight/Actuator/pumpFert').set(value);
    setState(() {
      _fertilizerOn = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final green = Colors.green;
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.green[700],
        title: const Text('GreenSight'),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.pushReplacementNamed(context, '/');
            }, // reserved: profile/settings nanti
            icon: const Icon(Icons.start, color: Colors.black),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ===== Hero / Overview =====
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade700, Colors.green.shade400],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '📍 Plant Location',
                    style: TextStyle(
                      color: Colors.green[50],
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'KKTM Petaling Jaya, Selangor',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ===== KPI Cards =====
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Key Metrics (Live)',
                style: TextStyle(
                  color: Colors.grey[900],
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: GridView.count(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.4,
                children: [
                  _StatCard(
                    title: 'Temperature',
                    value: '$tempValue°C',
                    trend: '+0.4',
                    icon: Icons.thermostat,
                    color: Color(0xFF81C784),
                  ),
                  _StatCard(
                    title: 'Humidity',
                    value: '$humValue%',
                    trend: '-1.2',
                    icon: Icons.water_drop,
                    color: Color(0xFF64B5F6),
                  ),
                  _StatCard(
                    title: 'Soil Moisture',
                    value: '$moistValue%',
                    trend: '+3.1',
                    icon: Icons.grass,
                    color: Color(0xFFA5D6A7),
                  ),
                  _StatCard(
                    title: 'Light (Lux)',
                    value: '$lightValue Lux',
                    trend: '+0.8',
                    icon: Icons.wb_sunny_outlined,
                    color: Color(0xFFFFF59D),
                    textColor: Colors.black87,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ===== Actuators =====
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Actuators',
                style: TextStyle(
                  color: Colors.grey[900],
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 10),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: GridView.count(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.10,
                children: [
                  _ActuatorCard(
                    icon: Icons.waterfall_chart,
                    title: 'Fertilizer Pump',
                    subtitle: _fertilizerOn ? 'ON' : 'OFF',
                    onColor: Colors.teal,
                    isOn: _fertilizerOn,
                    onChanged: (bool value){_updateFert(value);}
                  ),
                  _ActuatorCard(
                    icon: Icons.water,
                    title: 'Water Pump A',
                    subtitle: _waterPumpAOn ? 'ON' : 'OFF',
                    onColor: Colors.blue,
                    isOn: _waterPumpAOn,
                    onChanged: (bool value){_updatePumpA(value);}
                  ),
                  _ActuatorCard(
                    icon: Icons.water,
                    title: 'Water Pump B',
                    subtitle: _waterPumpBOn ? 'ON' : 'OFF',
                    onColor: Colors.indigo,
                    isOn: _waterPumpBOn,
                    onChanged: (bool value){_updatePumpB(value);}
                  ),
                  _ActuatorHintCard(
                    text:
                    'Tip: Long-press Actuator card to activate automation mode',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // === Small helpers ===

  Widget _heroPill({
    required IconData icon,
    required String label,
    required String value,
    Color? color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (color ?? Colors.white).withOpacity(0.25),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(color: Colors.green[50], fontSize: 12)),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

// ===== Widgets =====

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String trend;
  final IconData icon;
  final Color color;
  final Color? textColor;

  const _StatCard({
    required this.title,
    required this.value,
    required this.trend,
    required this.icon,
    required this.color,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final tc = textColor ?? Colors.white;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tc),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              color: tc,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Icon(
                trend.startsWith('-') ? Icons.south_east : Icons.north_east,
                size: 14,
                color: tc.withOpacity(0.9),
              ),
              const SizedBox(width: 4),
              Text(
                trend,
                style: TextStyle(color: tc.withOpacity(0.9), fontSize: 12),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.right,
                  style: TextStyle(color: tc.withOpacity(0.9), fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Card untuk actuator dengan vertical switch di penjuru bawah kanan.
class _ActuatorCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isOn;
  final ValueChanged<bool> onChanged;
  final Color onColor;

  const _ActuatorCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isOn,
    required this.onChanged,
    required this.onColor,
  });

  @override
  Widget build(BuildContext context) {
    final trackColor = MaterialStateProperty.resolveWith<Color?>((states) {
      if (states.contains(MaterialState.selected)) return onColor.withOpacity(0.6);
      return Colors.grey[400];
    });

    return GestureDetector(
      onLongPress: () {
        // Placeholder long-press (boleh ganti untuk buka rules dialog nanti)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hold: $title – auto-rules coming soon')),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 6),
            )
          ],
        ),
        child: Stack(
          children: [
            // Info kiri-atas (beri ruang kanan & bawah supaya tak bertembung dgn switch)
            Padding(
              padding: const EdgeInsets.only(right: 48, bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: onColor),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: isOn ? onColor : Colors.grey[700],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
            // Vertical switch betul-betul di bawah-kanan
            Positioned(
              right: 0,
              bottom: 0,
              child: RotatedBox(
                quarterTurns: 3, // 270° → vertical (naik/turun)
                child: Switch(
                  value: isOn,
                  onChanged: (v) => onChanged(v),
                  activeColor: Colors.white,
                  activeTrackColor: onColor,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: trackColor.resolve({}),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card hint / placeholder
class _ActuatorHintCard extends StatelessWidget {
  final String text;
  const _ActuatorHintCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.shade100),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.tips_and_updates, color: Colors.green),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: Colors.green[900]),
            ),
          ),
        ],
      ),
    );
  }
}
