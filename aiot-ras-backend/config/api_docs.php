<?php

return [
    'enabled' => filter_var(
        env('API_DOCS_ENABLED', env('APP_ENV') === 'local'),
        FILTER_VALIDATE_BOOLEAN
    ),
];
