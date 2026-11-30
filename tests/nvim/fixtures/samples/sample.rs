use std::collections::HashMap;

#[derive(Debug, Clone)]
struct Config {
    name: String,
    retries: u32,
}

impl Config {
    fn new(name: &str) -> Self {
        Self { name: name.to_string(), retries: 3 }
    }
}

fn main() {
    let mut seen: HashMap<String, u32> = HashMap::new();
    let cfg = Config::new("demo");
    seen.insert(cfg.name.clone(), cfg.retries);
    println!("{:?} {}", cfg, seen.len());
}
