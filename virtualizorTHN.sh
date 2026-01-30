#!/usr/bin/env bash

# Virtualizor License Bypass Script
# Refactored and De-obfuscated

VIRT_PATH="/usr/local/virtualizor"
LICENSE_FILE="$VIRT_PATH/license.php"
PHP_BIN="/usr/local/emps/bin/php"

echo "Applying Virtualizor License Bypass..."

# Check if Virtualizor is installed
if [[ ! -d "$VIRT_PATH" ]]; then
    echo "Error: Virtualizor path $VIRT_PATH not found. Please install Virtualizor first."
    exit 1
fi

# Ensure PHP binary exists
if [[ ! -f "$PHP_BIN" ]]; then
    PHP_BIN=$(command -v php)
    if [[ -z "$PHP_BIN" ]]; then
        echo "Error: PHP binary not found."
        exit 1
    fi
fi

# Remove immutable attribute if set
chattr -i "$LICENSE_FILE" 2>/dev/null

# Generate the license.php content using PHP
$PHP_BIN > "$LICENSE_FILE" << 'EOF'
<?php

function get_public_ip() {
    $sources = [
        'http://ifconfig.me/ip',
        'http://icanhazip.com',
        'http://ipecho.net/plain',
        'http://www.cpanel.net/showip.cgi'
    ];
    foreach ($sources as $url) {
        $ip = @file_get_contents($url);
        if ($ip !== false) {
            $ip = trim($ip);
            if (filter_var($ip, FILTER_VALIDATE_IP)) {
                return $ip;
            }
        }
    }
    return '127.0.0.1';
}

function soft_encode($txt) {
    $from = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j'];
    $to = ['!', '@', '#', '$', '%', '^', '&', '*', '(', ')'];
    $txt = base64_encode($txt);
    $txt = str_replace($from, $to, $txt);
    $txt = gzcompress($txt);
    return base64_encode($txt);
}

$ip = get_public_ip();
$ipx = str_replace('.', '', $ip);
$lictype = "1";
$lictest = "Unlimited";
$expiry = '29991231';
$act = "1";
$actext = "<font color=\"green\">Active</font>";

$license_template = "<?php

if(!defined('VIRTUALIZOR')){
    die('Hacking Attempt');
}

\$globals['license'] = 'VRTDVLPL-FULLANDFULL-TUHANTS75-INEEDMONEY-FORANEWSERVER-{$ipx}END';
\$globals['lictype'] = {$lictype};
\$globals['lictype_txt'] = '{$lictest}';
\$globals['active'] = {$act};
\$globals['active_txt'] = '{$actext}';
\$globals['licnumvs'] = 0;
\$globals['primary_ip'] = '{$ip}';
\$globals['licexpires'] = '{$expiry}';
\$globals['licexpires_txt'] = 'License active and unlimited. Enjoy!';

?>";

echo soft_encode($license_template);
?>
EOF

# Make immutable to prevent Virtualizor from overwriting it
chattr +i "$LICENSE_FILE" 2>/dev/null

echo "License bypass applied successfully to $LICENSE_FILE"
