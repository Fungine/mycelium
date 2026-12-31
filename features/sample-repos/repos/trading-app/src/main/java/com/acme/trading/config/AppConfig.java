package com.acme.trading.config;

import com.acme.notify.MailSender;
import com.acme.notify.MessageFormatter;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class AppConfig {

    @Bean
    public MessageFormatter messageFormatter() {
        return new MessageFormatter("application");
    }

    @Bean
    public MailSender mailSender() {
        return new MailSender("mail.java.example.invalid", "");
    }
}
