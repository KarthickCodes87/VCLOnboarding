vcl 4.1;

import std;

sub vcl_recv {
    # Only normalize if a query string exists
    if (req.url ~ "\?") {
        # 1. Strip common marketing & analytics tracking parameters
        set req.url = regsuball(req.url, "([\?&])(utm_[^=]+|fbclid|gclid|msclkid|_ga)=[^&]*", "\1");

        # 2. Clean up duplicate ampersands (e.g., ?a=1&&b=2 -> ?a=1&b=2)
        set req.url = regsuball(req.url, "&+", "&");

        # 3. Clean up leading ampersand right after '?' (e.g., ?&a=1 -> ?a=1)
        set req.url = regsub(req.url, "\?&", "?");

        # 4. Remove trailing '?' or '&' if all parameters were stripped
        set req.url = regsub(req.url, "[\?&]+$", "");

        # 5. Sort remaining query parameters alphabetically (built-in std VMOD)
        if (req.url ~ "\?") {
            set req.url = std.querysort(req.url);
        }
    }

    # Normalize lowercase host header to prevent case-sensitive cache fragmentation
    if (req.http.Host) {
        set req.http.Host = std.tolower(req.http.Host);
    }

    return (hash);
}

sub vcl_deliver {
    # Expose the normalized URL in a debug header to verify behavior
    set resp.http.X-Normalized-URL = req.url;

    if (obj.hits > 0) {
        set resp.http.X-Cache = "HIT";
    } else {
        set resp.http.X-Cache = "MISS";
    }
    return (deliver);
}
