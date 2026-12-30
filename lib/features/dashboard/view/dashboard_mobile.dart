import 'package:flutter/material.dart';

import 'package:aqvionai/features/billing/view/plan_notice.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_header.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_sidebar.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';
import 'package:aqvionai/features/workspace/view/open_window.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

class DashboardMobile extends StatefulWidget {

  const DashboardMobile({super.key});


  @override
  State<DashboardMobile> createState() =>
      _DashboardMobileState();

}


class _DashboardMobileState extends State<DashboardMobile> {


  int currentIndex = 0;


  void openTerminal() =>
      openWindow(Navigator.of(context), WorkKind.terminal);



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



      drawer: const Drawer(
        backgroundColor: Colors.white,
        child: DashboardMenu(inDrawer: true),
      ),



      body: Column(

        children: [

          const DashboardHeader(),
          const PlanNotice(),

          Expanded(child: SingleChildScrollView(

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

                      color: Color(0xFF111827),

                      fontSize:26,

                      fontWeight: FontWeight.bold,

                    ),

                  ),



                  SizedBox(height:10),



                  Text(

                    "Welcome to Aqvion AI DevOps Platform",

                    textAlign: TextAlign.center,

                    style: TextStyle(color: Color(0xFF4B5563)),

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


                DashboardCard(
                    Icons.dock,
                    "Docker",
                    onTap: () => openWindow(Navigator.of(context), WorkKind.docker)
                ),


                const DashboardCard(
                    Icons.cloud,
                    "Kubernetes"
                ),


                DashboardCard(
                    Icons.monitor_heart,
                    "Activity",
                    onTap: () => openWindow(Navigator.of(context), WorkKind.activity)
                ),


                DashboardCard(
                    Icons.folder,
                    "Files",
                    onTap: () => openWindow(Navigator.of(context), WorkKind.files)
                ),


                DashboardCard(
                    Icons.article,
                    "Logs",
                    onTap: () => openWindow(Navigator.of(context), WorkKind.services)
                ),


                DashboardCard(
                    Icons.settings,
                    "Services",
                    onTap: () => openWindow(Navigator.of(context), WorkKind.services)
                ),


              ],

            ),


          ],

        ),

      )),

        ],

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