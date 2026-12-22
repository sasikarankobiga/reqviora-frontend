const apiBaseUrl = String.fromEnvironment(
  'REQVIORA_API_BASE_URL',
  defaultValue: 'https://localhost:5266',
);
const isLocalDemo = bool.fromEnvironment(
  'REQVIORA_LOCAL_DEMO',
  defaultValue: false,
);
