package com.acme.trading;

import static org.junit.jupiter.api.Assertions.assertEquals;

import com.acme.notify.MailSender;
import com.acme.notify.MessageFormatter;
import com.acme.trading.web.ReportStarter;
import org.apache.camel.ProducerTemplate;
import org.junit.jupiter.api.Test;
import org.springframework.context.support.ClassPathXmlApplicationContext;

class AppContextTest {

    static final ClassPathXmlApplicationContext CONTEXT = new ClassPathXmlApplicationContext("app-context.xml");

    @Test
    void aLaterJavaClassReplacesAnEarlierOne() {
        assertEquals("application", CONTEXT.getBean(MessageFormatter.class).origin());
    }

    @Test
    void theLibrarysXmlBeanAndFileWin() {
        assertEquals("mail.library.example.invalid", CONTEXT.getBean(MailSender.class).host());
    }

    @Test
    void theRouteFindsTheServiceByItsBeanName() {
        assertEquals("Trades: T-1", CONTEXT.getBean(ProducerTemplate.class).requestBody("direct:confirm", "T-1", String.class));
    }

    @Test
    void theReportIsFetchedByItsBeanName() {
        assertEquals("Trades", ReportStarter.start(CONTEXT));
    }
}
