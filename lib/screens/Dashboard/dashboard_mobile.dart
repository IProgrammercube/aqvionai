import 'package:flutter/material.dart';
import '../terminal_screen.dart';
import 'terminal_screen.dart';


class DashboardMobile extends StatefulWidget {

  const DashboardMobile({super.key});


  @override
  State<DashboardMobile> createState() =>
      _DashboardMobileState();

}


class _DashboardMobileState extends State<DashboardMobile> {


  int currentIndex = 0;


  void openTerminal() {

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const TerminalScreen(),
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

          children: const [

            DrawerHeader(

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


            ListTile(
              leading: Icon(Icons.dashboard),
              title: Text("Dashboard"),
            ),


            ListTile(
              leading: Icon(Icons.dns),
              title: Text("Servers"),
            ),


            ListTile(
              leading: Icon(Icons.terminal),
              title: Text("Terminal"),
            ),


            ListTile(
              leading: Icon(Icons.dock),
              title: Text("Docker"),
            ),


            ListTile(
              leading: Icon(Icons.cloud),
              title: Text("Kubernetes"),
            ),


            ListTile(
              leading: Icon(Icons.monitor_heart),
              title: Text("Monitoring"),
            ),


            ListTile(
              leading: Icon(Icons.folder),
              title: Text("File Manager"),
            ),


            ListTile(
              leading: Icon(Icons.article),
              title: Text("Logs"),
            ),


            ListTile(
              leading: Icon(Icons.settings),
              title: Text("Services"),
            ),


            ListTile(
              leading: Icon(Icons.rocket_launch),
              title: Text("Deployments"),
            ),


            ListTile(
              leading: Icon(Icons.people),
              title: Text("Users & Roles"),
            ),


            ListTile(
              leading: Icon(Icons.key),
              title: Text("SSH Keys"),
            ),


            Divider(),


            ListTile(
              leading: Icon(Icons.settings_applications),
              title: Text("Settings"),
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


              children: const [


                DashboardCard(
                    Icons.dns,
                    "Servers"
                ),


                DashboardCard(
                    Icons.terminal,
                    "Terminal"
                ),


                DashboardCard(
                    Icons.dock,
                    "Docker"
                ),


                DashboardCard(
                    Icons.cloud,
                    "Kubernetes"
                ),


                DashboardCard(
                    Icons.monitor_heart,
                    "Monitoring"
                ),


                DashboardCard(
                    Icons.folder,
                    "Files"
                ),


                DashboardCard(
                    Icons.article,
                    "Logs"
                ),


                DashboardCard(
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


          if(value == 2) {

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



  const DashboardCard(
      this.icon,
      this.title,
      {super.key}
      );



  @override
  Widget build(BuildContext context) {


    return Card(

      elevation:2,


      shape: RoundedRectangleBorder(

        borderRadius:
        BorderRadius.circular(14),

      ),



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

    );


  }

}