/* 
Client -> akamai (HTTPS) -> Varnish -> origin

For SR, synthetic test objects (typically /akamai/testobject.html or /akamai/sureroute-test-object.html) are used to measure route performance. 
VCL should intercept these requests and return a fast 200 OK without hitting your backend application
*/

include "akamai.vcl";

sub vcl_init {
  new sureroute = akamai.sureroute();
}

sub vcl_recv {
  if (req.url == "/akamai/sureroute-test-object.html") {
    set req.backend_hint = sureroute.backend();
    unset req.http.cookie;
    unset req.http.authorization;
    return (hash);
  }
}
