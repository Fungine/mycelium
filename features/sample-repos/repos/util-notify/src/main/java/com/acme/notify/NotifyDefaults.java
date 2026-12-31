package com.acme.notify;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class NotifyDefaults {

    @Bean
    public MessageFormatter messageFormatter() {
        return new MessageFormatter("library");
    }
}
