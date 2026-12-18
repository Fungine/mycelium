package com.acme.trading;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestMethod;

@RequestMapping(path = "items/")
public class ItemController {
    @GetMapping({"{id}", "{id:[0-9]+}/detail/"})
    public void get() {
    }

    @RequestMapping(value = "/all", method = RequestMethod.DELETE)
    public void deleteAll() {
    }

    @RequestMapping("/any")
    public void any() {
    }
}
