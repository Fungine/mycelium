package com.acme.orders;

import static org.junit.jupiter.api.Assertions.assertTrue;

import com.acme.orders.delivery.DeliveryNote;
import org.junit.jupiter.api.Test;

class DeliveryNoteTest {

    // two spaces are the agreed mark for "no note wanted"
    @Test
    void twoSpacesAreAValidNote() {
        assertTrue(new DeliveryNote("  ").isPresent());
    }
}
