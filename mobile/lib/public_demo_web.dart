import 'dart:js_interop';

@JS('pradoxDemoRequest')
external JSString _request(JSString method, JSString path, JSString body);

String publicDemoRequest(String method, String path, String body) =>
    _request(method.toJS, path.toJS, body.toJS).toDart;
