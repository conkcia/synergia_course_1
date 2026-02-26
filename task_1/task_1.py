def sum_negative_between_min_max(arr):
    if len(arr) < 2:
        return 0

    min_index = arr.index(min(arr))
    max_index = arr.index(max(arr))

    start = min(min_index, max_index)
    end = max(min_index, max_index)

    negative_sum = sum(x for x in arr[start + 1:end] if x < 0)

    return negative_sum


if __name__ == "__main__":
    n = int(input("Введите размер массива: "))
    arr = list(map(int, input("Введите элементы массива через пробел: ").split()))

    if len(arr) != n:
        print("Ошибка: количество элементов не соответствует размеру массива.")
    else:
        result = sum_negative_between_min_max(arr)
        print("Сумма отрицательных элементов:", result)