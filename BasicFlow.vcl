vcl 4.1;

backend default {
    .host = "127.0.0.1";
    .port = "8080";
}

# Restrict PURGE requests to localhost
acl purge_acl {
    "localhost";
    "127.0.0.1";
}

sub vcl_recv {
    # Handle PURGE requests
    if (req.method == "PURGE") {
        if (!client.ip ~ purge_acl) {
            return (synth(405, "Method Not Allowed"));
        }
        return (purge);
    }

    # Normalize URL by stripping tracking query parameters
    if (req.url ~ "\?") {
        set req.url = regsuball(req.url, "([\?&])(utm_[^=]+|fbclid)=[^&]*", "\1");
        set req.url = regsuball(req.url, "[\?&]+$", "");
    }

    # Strip cookies on static assets so they can be cached
    if (req.url ~ "\.(css|js|png|jpg|gif|ico)$") {
        unset req.http.Cookie;
    }

    # Bypass cache if session cookie exists
    if (req.http.Cookie ~ "session_id") {
        return (pass);
    }

    return (hash);
}

sub vcl_backend_response {
    # Cache successful responses for 2 minutes, serve stale for 10 minutes
    if (beresp.status == 200) {
        set beresp.ttl = 2m;
        set beresp.grace = 10m;
    }
    
    # Remove backend-specific headers
    unset beresp.http.X-Powered-By;
    return (deliver);
}

sub vcl_deliver {
    # Add custom debug header showing HIT or MISS
    if (obj.hits > 0) {
        set resp.http.X-Cache = "HIT";
        set resp.http.X-Cache-Hits = obj.hits;
    } else {
        set resp.http.X-Cache = "MISS";
    }
    return (deliver);
}
