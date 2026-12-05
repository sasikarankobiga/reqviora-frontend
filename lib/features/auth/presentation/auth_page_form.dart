part of 'auth_page.dart';

extension _AuthPageForm on _AuthPageState {
  Widget _buildAuthForm(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._buildCredentialFields(context),
              ..._buildVerificationFields(context),
              ..._buildFeedbackFields(context),
            ],
          ),
        ),
      ),
    );
  }
}
