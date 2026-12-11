<?php
// Lines added to wp-config.php above "That's all, stop editing!".
// (Database credentials and salts are intentionally NOT in this repo.)
define( 'DISALLOW_FILE_EDIT', true );   // no theme/plugin code editor in the dashboard
define( 'FORCE_SSL_ADMIN', true );      // admin and logins only over HTTPS
define( 'WP_AUTO_UPDATE_CORE', true );  // automatic core security updates
