resource "aws_cloudfront_function" "canonical_redirect" {
  name    = "residencia-foundation-frontend-canonical-redirect"
  runtime = "cloudfront-js-2.0"
  publish = true

  code = <<-JAVASCRIPT
    function handler(event) {
      var request = event.request;
      var canonicalHost = ${jsonencode(var.domain_name)};
      var host = request.headers.host;

      if (!host || host.value.toLowerCase() !== 'www.' + canonicalHost.toLowerCase()) {
        return request;
      }

      var parameters = [];
      var querystring = request.querystring;
      // multiValue já inclui o primeiro valor, inclusive quando ele está vazio.
      Object.keys(querystring).forEach(function (name) {
        var parameter = querystring[name];
        var values = parameter.multiValue || [parameter];
        values.forEach(function (entry) {
          parameters.push(name + '=' + entry.value);
        });
      });

      var location = 'https://' + canonicalHost + request.uri;
      if (parameters.length > 0) {
        location += '?' + parameters.join('&');
      }

      // O 301 com no-store permite testar o redirecionamento antes de torná-lo permanente.
      return {
        statusCode: 301,
        statusDescription: 'Found',
        headers: {
          'location': { value: location },
          'cache-control': { value: 'no-store' }
        }
      };
    }
  JAVASCRIPT
}
