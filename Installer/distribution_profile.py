"""Validate embedded Developer ID profiles before creating a public package."""
from datetime import datetime, timezone


def validate_profile(profile, bundle_id, team_id, driver=False):
    label = f'Distribution profile for {bundle_id}'
    def require(condition, message):
        if not condition:
            raise ValueError(f'{label}: {message}')
    entitlements = profile.get('Entitlements', {})
    require(profile.get('ProvisionsAllDevices') is True,
            'a Developer ID profile for all devices is required')
    require(not profile.get('ProvisionedDevices'), 'device-limited development profiles cannot be distributed')
    require(not entitlements.get('get-task-allow') and not entitlements.get('com.apple.security.get-task-allow'),
            'debugging entitlement is enabled')
    require(team_id in profile.get('TeamIdentifier', []), 'signing team does not match')
    identifier = entitlements.get('com.apple.application-identifier', entitlements.get('application-identifier'))
    require(identifier == f'{team_id}.{bundle_id}', 'application identifier does not match')
    expiry = profile.get('ExpirationDate')
    require(isinstance(expiry, datetime), 'expiration date is missing')
    if expiry.tzinfo is None:
        expiry = expiry.replace(tzinfo=timezone.utc)
    require(expiry > datetime.now(timezone.utc), 'profile has expired')
    if driver:
        require(entitlements.get('com.apple.developer.driverkit') is True, 'DriverKit capability is missing')
        require(entitlements.get('com.apple.developer.driverkit.family.serial') is True, 'serial capability is missing')
        matches = entitlements.get('com.apple.developer.driverkit.transport.usb', [])
        require(any(isinstance(m, dict) and m.get('idVendor') in (5701, '*')
                    and m.get('idProduct', '*') in (131, '*') for m in matches),
                'USB entitlement does not permit Entrega 1645:0083')
    else:
        require(entitlements.get('com.apple.developer.system-extension.install') is True,
                'system-extension installation capability is missing')
