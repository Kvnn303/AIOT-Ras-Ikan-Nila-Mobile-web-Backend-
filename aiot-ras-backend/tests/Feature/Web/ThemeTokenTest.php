<?php

namespace Tests\Feature\Web;

use Tests\TestCase;

class ThemeTokenTest extends TestCase
{
    /**
     * Memastikan app.css menyelaraskan token tema dengan DESIGN.md dan tidak memuat warna usang.
     */
    public function test_app_css_contains_design_tokens_and_no_stale_colors(): void
    {
        $cssPath = resource_path('css/app.css');
        $this->assertFileExists($cssPath);

        $cssContent = (string) file_get_contents($cssPath);

        // Pastikan hex lama/stale tidak ada (case-insensitive)
        $staleHexCodes = [
            '0d9488',
            '16a34a',
            'd97706',
            'dc2626',
        ];

        foreach ($staleHexCodes as $hex) {
            $this->assertStringNotContainsStringIgnoringCase(
                $hex,
                $cssContent,
                "app.css tidak boleh memuat hex usang #{$hex}"
            );
        }

        // Pastikan hex token DESIGN.md wajib ada (case-insensitive)
        $requiredHexCodes = [
            '0B6E78',
            '157A43',
            'B3261E',
        ];

        foreach ($requiredHexCodes as $hex) {
            $this->assertStringContainsStringIgnoringCase(
                $hex,
                $cssContent,
                "app.css wajib memuat hex token #{$hex} dari DESIGN.md"
            );
        }
    }
}
