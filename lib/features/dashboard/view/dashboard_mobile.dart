import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/auth/view_model/session_view_model.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';
import 'package:aqvionai/features/terminal/view/terminal_screen.dart';

class DashboardMobile extends ConsumerStatefulWidget {

  const DashboardMobile({super.key});


  @override
  ConsumerState<DashboardMobile> createState() =>
      _DashboardMobileState();

}


class _DashboardMobileState extends ConsumerState<DashboardMobile> {


  int currentIndex = 0;


  void openTerminal() {

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const TerminalScreen(),
      ),
    );

  }



  void openServers() {

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ServerListScreen(),
      ),
    );

  }



  @override
  Widget build(BuildContext context) {

    return Scaffold(

      backgroundColor: const Color(0xffF5F7FA),


      appBar: AppBar(

        elevation: 0,

        backgroundColor: Colors.white,

        foregroundColor: Colors.black,

        title: const Text(
          "Aqvion AI",
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

      ),



      drawer: Drawer(

        child: ListView(

          padding: EdgeInsets.zero,

          children: [

            const DrawerHeader(

              decoration: BoxDecoration(
                color: Color(0xff4F46E5),
              ),

              child: Align(

                alignment: Alignment.bottomLeft,

                child: Text(

                  "Aqvion AI",

                  style: TextStyle(

                    color: Colors.white,

                    fontSize: 28,

                    fontWeight: FontWeight.bold,

                  ),

                ),

              ),

            ),


            const ListTile(
              leading: Icon(Icons.dashboard),
              title: Text("Dashboard"),
            ),


            ListTile(
              leading: const Icon(Icons.dns),
              title: const Text("Servers"),
              onTap: () {
                Navigator.pop(context);
                openServers();
              },
            ),


            const ListTile(
              leading: Icon(Icons.terminal),
              title: Text("Terminal"),
            ),


            const ListTile(
              leading: Icon(Icons.dock),
              title: Text("Docker"),
            ),


            const ListTile(
              leading: Icon(Icons.cloud),
              title: Text("Kubernetes"),
            ),


            const ListTile(
              leading: Icon(Icons.monitor_heart),
              title: Text("Monitoring"),
            ),


            const ListTile(
              leading: Icon(Icons.folder),
              title: Text("File Manager"),
            ),


            const ListTile(
              leading: Icon(Icons.article),
              title: Text("Logs"),
            ),


            const ListTile(
              leading: Icon(Icons.settings),
              title: Text("Services"),
            ),


            const ListTile(
              leading: Icon(Icons.rocket_launch),
              title: Text("Deployments"),
            ),


            const ListTile(
              leading: Icon(Icons.people),
              title: Text("Users & Roles"),
            ),


            const ListTile(
              leading: Icon(Icons.key),
              title: Text("SSH Keys"),
            ),


            const Divider(),


            const ListTile(
              leading: Icon(Icons.settings_applications),
              title: Text("Settings"),
            ),


            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text("Log out"),
              onTap: () => ref.read(sessionProvider.notifier).logout(),
            ),

          ],

        ),

      ),



      body: SingleChildScrollView(

        padding: const EdgeInsets.all(16),


        child: Column(

          children: [


            Container(

              width: double.infinity,

              padding: const EdgeInsets.all(25),


              decoration: BoxDecoration(

                color: Colors.white,

                borderRadius:
                BorderRadius.circular(16),

              ),



              child: const Column(

                children: [


                  Icon(

                    Icons.dashboard,

                    size: 60,

                    color: Color(0xff4F46E5),

                  ),


                  SizedBox(height:15),



                  Text(

                    "Dashboard",

                    style: TextStyle(

                      fontSize:26,

                      fontWeight: FontWeight.bold,

                    ),

                  ),



                  SizedBox(height:10),



                  Text(

                    "Welcome to Aqvion AI DevOps Platform",

                    textAlign: TextAlign.center,

                  ),


                ],

              ),

            ),



            const SizedBox(height:20),



            GridView.count(

              crossAxisCount:2,

              shrinkWrap:true,

              physics:
              const NeverScrollableScrollPhysics(),


              crossAxisSpacing:12,

              mainAxisSpacing:12,


              children: [


                DashboardCard(
                    Icons.dns,
                    "Servers",
                    onTap: openServers
                ),


                const DashboardCard(
                    Icons.terminal,
                    "Terminal"
                ),


                const DashboardCard(
                    Icons.dock,
                    "Docker"
                ),


                const DashboardCard(
                    Icons.cloud,
                    "Kubernetes"
                ),


                const DashboardCard(
                    Icons.monitor_heart,
                    "Monitoring"
                ),


                const DashboardCard(
                    Icons.folder,
                    "Files"
                ),


                const DashboardCard(
                    Icons.article,
                    "Logs"
                ),


                const DashboardCard(
                    Icons.settings,
                    "Services"
                ),


              ],

            ),


          ],

        ),

      ),




      bottomNavigationBar: BottomNavigationBar(

        currentIndex: currentIndex,


        onTap: (value) {


          if(value == 1) {

            openServers();

          }

          else if(value == 2) {

            openTerminal();

          }

          else {


            setState(() {

              currentIndex = value;

            });


          }


        },


        selectedItemColor:
        const Color(0xff4F46E5),


        type:
        BottomNavigationBarType.fixed,


        items: const [


          BottomNavigationBarItem(

            icon: Icon(Icons.dashboard),

            label:"Dashboard",

          ),



          BottomNavigationBarItem(

            icon: Icon(Icons.dns),

            label:"Servers",

          ),



          BottomNavigationBarItem(

            icon: Icon(Icons.terminal),

            label:"Terminal",

          ),



          BottomNavigationBarItem(

            icon: Icon(Icons.more_horiz),

            label:"More",

          ),


        ],

      ),

    );

  }

}




class DashboardCard extends StatelessWidget {


  final IconData icon;

  final String title;

  final VoidCallback? onTap;



  const DashboardCard(
      this.icon,
      this.title,
      {this.onTap, super.key}
      );



  @override
  Widget build(BuildContext context) {


    return Card(

      elevation:2,


      shape: RoundedRectangleBorder(

        borderRadius:
        BorderRadius.circular(14),

      ),



      clipBehavior: Clip.antiAlias,

      child: InkWell(

        onTap: onTap,

        child: Column(


        mainAxisAlignment:
        MainAxisAlignment.center,


        children: [


          Icon(

            icon,

            size:40,

            color:
            const Color(0xff4F46E5),

          ),



          const SizedBox(height:12),



          Text(

            title,

            style:
            const TextStyle(

              fontWeight:
              FontWeight.bold,

            ),

          ),


        ],

        ),

      ),

    );


  }

}