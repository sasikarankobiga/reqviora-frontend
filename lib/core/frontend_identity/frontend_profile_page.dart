import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_shell.dart';
import '../../app/theme.dart';
import 'frontend_identity.dart';

/// Editable local profile, with no false server account-security claims.
class FrontendProfilePage extends StatefulWidget {
  const FrontendProfilePage({super.key});
  @override
  State<FrontendProfilePage> createState() => _FrontendProfilePageState();
}
class _FrontendProfilePageState extends State<FrontendProfilePage> {
  late final _name = TextEditingController(text: frontendIdentity.displayName);
  String? _message;
  @override
  void dispose() { _name.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AppShell(
    pageTitle: 'Account & Security', child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 820),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('My Account',style:TextStyle(fontSize:29,fontWeight:FontWeight.w900,
        color:AppColors.ink)),
      const SizedBox(height:5),
      const Text('Your REQVIORA workspace profile',
        style:TextStyle(color:AppColors.muted)),
      const SizedBox(height:23),
      Card(child:Padding(padding:const EdgeInsets.all(24),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          CircleAvatar(radius:34,backgroundColor:const Color(0xFFE8DFFF),
            child:Text(frontendIdentity.initials,style:const TextStyle(
              fontSize:21,color:AppColors.purple,fontWeight:FontWeight.w900))),
          const SizedBox(height:18),
          TextField(controller:_name,decoration:const InputDecoration(
            labelText:'Full name',prefixIcon:Icon(Icons.person_outline))),
          const SizedBox(height:14),
          TextFormField(initialValue:frontendIdentity.email ?? '',readOnly:true,
            decoration:const InputDecoration(labelText:'Email address',
              prefixIcon:Icon(Icons.email_outlined))),
          const SizedBox(height:15),
          FilledButton.icon(onPressed:(){
            setState(() => _message = frontendIdentity.updateName(_name.text)
              ?'Profile updated on this device.' :'Enter a valid display name.');
          },icon:const Icon(Icons.save_outlined),label:const Text('Save changes')),
          if(_message!=null)Padding(padding:const EdgeInsets.only(top:12),
            child:Text(_message!,style:const TextStyle(color:AppColors.muted))),
        ]))),
      const SizedBox(height:15),
      Card(child:Padding(padding:const EdgeInsets.all(24),child:Column(
        crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('Account access',style:TextStyle(fontSize:17,
            fontWeight:FontWeight.w800)),
          const SizedBox(height:6),
          const Text('Your current account and project data live only on this browser. '
            'Server identity, email delivery and multi-factor authentication '
            'require a connected backend.',style:TextStyle(
              fontSize:12,color:AppColors.muted,height:1.5)),
          const SizedBox(height:15),
          OutlinedButton.icon(onPressed:()=>context.go('/forgot-password'),
            icon:const Icon(Icons.lock_reset_outlined),
            label:const Text('Reset local password')),
          const SizedBox(height:12),
          TextButton.icon(onPressed:(){
            frontendIdentity.signOut();context.go('/login');
          },icon:const Icon(Icons.logout),label:const Text('Log out')),
        ]))),
    ]),
  ));
}
