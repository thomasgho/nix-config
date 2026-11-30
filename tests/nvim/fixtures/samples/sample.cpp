#include <iostream>
#include <vector>

namespace demo {

template <typename T>
class Stack {
  public:
    void push(const T &value) { items_.push_back(value); }
    bool empty() const noexcept { return items_.empty(); }

  private:
    std::vector<T> items_;
};

} // namespace demo

int main() {
    demo::Stack<int> s;
    s.push(42);
    std::cout << (s.empty() ? "empty" : "full") << '\n';
    return 0;
}
