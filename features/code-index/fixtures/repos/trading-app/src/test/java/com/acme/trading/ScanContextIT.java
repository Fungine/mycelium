package com.acme.trading;

import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.context.annotation.ComponentScan;
import org.springframework.context.annotation.Configuration;
import org.springframework.test.context.ContextConfiguration;
import org.springframework.test.context.junit.jupiter.SpringExtension;

@ExtendWith(SpringExtension.class)
@ContextConfiguration(classes = ScanContextIT.ScanConfig.class)
class ScanContextIT {
    @Configuration
    @ComponentScan("com.acme.notify.scan")
    static class ScanConfig {
    }
}
