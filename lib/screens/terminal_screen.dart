import 'package:flutter/material.dart';

class TerminalScreen extends StatefulWidget {
  const TerminalScreen({super.key});

  @override
  State<TerminalScreen> createState() => _TerminalScreenState();
}

class _TerminalScreenState extends State<TerminalScreen> {

  final TextEditingController commandController =
  TextEditingController();

  List<String> terminalOutput = [
    "Aqvion AI Terminal",
    "Connected: Waiting for server..."
  ];


  void executeCommand() {

    String command = commandController.text;

    if(command.isEmpty) return;

    setState(() {

      terminalOutput.add("\$ $command");

      // Temporary response
      terminalOutput.add(
          "Command received successfully"
      );

      commandController.clear();

    });

  }


  @override
  Widget build(BuildContext context) {

    return Scaffold(

      backgroundColor: Colors.black,

      appBar: AppBar(
        title: const Text(
            "Aqvion Terminal"
        ),
      ),


      body: Column(

        children: [

          Expanded(

            child: ListView.builder(

              padding: const EdgeInsets.all(16),

              itemCount: terminalOutput.length,

              itemBuilder: (context,index){

                return Text(

                  terminalOutput[index],

                  style: const TextStyle(
                    color: Colors.green,
                    fontFamily: "monospace",
                    fontSize: 15,
                  ),

                );

              },

            ),

          ),


          Container(

            padding: const EdgeInsets.all(10),

            child: Row(

              children: [

                const Text(
                  "\$",
                  style: TextStyle(
                      color: Colors.green,
                      fontSize:20
                  ),
                ),


                const SizedBox(width:10),


                Expanded(

                  child: TextField(

                    controller: commandController,

                    style: const TextStyle(
                        color: Colors.white
                    ),

                    decoration: const InputDecoration(

                        hintText:
                        "Enter command",

                        hintStyle:
                        TextStyle(
                            color: Colors.grey
                        )

                    ),

                    onSubmitted: (_){
                      executeCommand();
                    },

                  ),

                )

              ],

            ),

          )

        ],

      ),

    );

  }

}