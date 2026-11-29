<?php
declare(strict_types=1);

function barangay_localities(): array
{
    static $locations;

    if ($locations === null) {
        $locations = [];
        foreach (['albay', 'sorsogon'] as $province) {
            $dataset = json_decode(
                file_get_contents(__DIR__ . '/' . $province . '-locations.json'),
                true,
                512,
                JSON_THROW_ON_ERROR
            );
            foreach ($dataset['localities'] as $code => $locality) {
                $locations[$code] = $locality + ['province' => $dataset['province']];
            }
        }
    }

    return $locations;
}

/** Match names saved by the older free text form to the current selectors. */
function barangay_profile_selection(array $profile): array
{
    $parts = array_map('trim', explode(',', $profile['location'] ?? '', 3));
    $normalizeCity = static fn (string $name): string =>
        mb_strtolower(trim(preg_replace('/^city of\s+|\s+city$/i', '', $name)));
    $normalizeBarangay = static fn (string $name): string =>
        mb_strtolower(trim(preg_replace('/^(?:barangay|bgy\.?)\s+/i', '', $name)));
    $savedCity = $normalizeCity($parts[0]);
    $savedBarangay = $normalizeBarangay($profile['barangay_name'] ?? '');

    $cityCode = '';
    $barangayCode = '';
    foreach (barangay_localities() as $localityCode => $locality) {
        if ($normalizeCity($locality['name']) !== $savedCity ||
            (isset($parts[1]) && strcasecmp($parts[1], $locality['province']) !== 0)) {
            continue;
        }

        $cityCode = $localityCode;
        foreach ($locality['barangays'] as $code => $name) {
            if ($normalizeBarangay($name) === $savedBarangay) {
                $barangayCode = $code;
                break;
            }
        }
        break;
    }

    return ['city_code' => $cityCode, 'barangay_code' => $barangayCode];
}

function barangay_profile_name(string $name): string
{
    return mb_strtoupper('Barangay ' . preg_replace('/^(?:barangay|bgy\.?)\s+/i', '', $name));
}
