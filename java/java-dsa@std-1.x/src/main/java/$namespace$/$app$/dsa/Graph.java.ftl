package <#if namespace??>${namespace}.</#if>${app.name}.dsa;
import java.util.*;
import java.util.function.Function;

public class Graph<R, V, E> {

  private final R root;
  private final List<V> vertices;
  private final List<E> edges;

  private final Function<V, ?> vertexIdExtractor;
  private final Function<E, ?> edgeFromIdExtractor;
  private final Function<E, ?> edgeToIdExtractor;

  private final Map<Object, V> vertexMap = new LinkedHashMap<>();
  private final Map<Object, List<E>> outEdgesMap = new LinkedHashMap<>();
  private final Map<Object, List<E>> inEdgesMap = new LinkedHashMap<>();

  public Graph(
      R root,
      List<V> vertices,
      List<E> edges,
      Function<V, ?> vertexIdExtractor,
      Function<E, ?> edgeFromIdExtractor,
      Function<E, ?> edgeToIdExtractor) {
    this.root = root;
    this.vertices = vertices != null ? Collections.unmodifiableList(new ArrayList<>(vertices)) : Collections.emptyList();
    this.edges = edges != null ? Collections.unmodifiableList(new ArrayList<>(edges)) : Collections.emptyList();
    this.vertexIdExtractor = Objects.requireNonNull(vertexIdExtractor, "vertexIdExtractor must not be null");
    this.edgeFromIdExtractor = Objects.requireNonNull(edgeFromIdExtractor, "edgeFromIdExtractor must not be null");
    this.edgeToIdExtractor = Objects.requireNonNull(edgeToIdExtractor, "edgeToIdExtractor must not be null");
    initIndex();
  }

  private void initIndex() {
    for (V v : this.vertices) {
      if (v == null) {
        continue;
      }
      Object id = vertexIdExtractor.apply(v);
      if (id != null) {
        vertexMap.put(id, v);
        outEdgesMap.putIfAbsent(id, new ArrayList<>());
        inEdgesMap.putIfAbsent(id, new ArrayList<>());
      }
    }
    for (E e : this.edges) {
      if (e == null) {
        continue;
      }
      Object fromId = edgeFromIdExtractor.apply(e);
      Object toId = edgeToIdExtractor.apply(e);
      if (fromId != null) {
        outEdgesMap.computeIfAbsent(fromId, k -> new ArrayList<>()).add(e);
      }
      if (toId != null) {
        inEdgesMap.computeIfAbsent(toId, k -> new ArrayList<>()).add(e);
      }
    }
  }

  // ==================== 基础信息 ====================

  public R getRoot() {
    return root;
  }

  public List<V> getVertices() {
    return vertices;
  }

  public List<E> getEdges() {
    return edges;
  }

  public V getVertex(Object vertexId) {
    return vertexId == null ? null : vertexMap.get(vertexId);
  }

  // ==================== 判断方法 ====================

  public boolean isEmpty() {
    return vertices.isEmpty();
  }

  public boolean containsVertex(V vertex) {
    return vertex != null && containsVertexById(vertexIdExtractor.apply(vertex));
  }

  public boolean containsVertexById(Object vertexId) {
    return vertexId != null && vertexMap.containsKey(vertexId);
  }

  public boolean hasEdge(V from, V to) {
    if (from == null || to == null) {
      return false;
    }
    return hasEdgeById(vertexIdExtractor.apply(from), vertexIdExtractor.apply(to));
  }

  public boolean hasEdgeById(Object fromId, Object toId) {
    if (fromId == null || toId == null) {
      return false;
    }
    for (E edge : outEdgesMap.getOrDefault(fromId, Collections.emptyList())) {
      if (Objects.equals(edgeToIdExtractor.apply(edge), toId)) {
        return true;
      }
    }
    return false;
  }

  public boolean isRootVertex(V vertex) {
    return vertex != null && getInDegree(vertex) == 0 && containsVertex(vertex);
  }

  public boolean isLeafVertex(V vertex) {
    return vertex != null && getOutDegree(vertex) == 0 && containsVertex(vertex);
  }

  public boolean isReachable(V from, V to) {
    if (from == null || to == null) {
      return false;
    }
    return isReachableById(vertexIdExtractor.apply(from), vertexIdExtractor.apply(to));
  }

  public boolean isReachableById(Object fromId, Object toId) {
    if (fromId == null || toId == null) {
      return false;
    }
    if (Objects.equals(fromId, toId)) {
      return containsVertexById(fromId);
    }
    Set<Object> visited = new HashSet<>();
    Queue<Object> queue = new LinkedList<>();
    visited.add(fromId);
    queue.offer(fromId);
    while (!queue.isEmpty()) {
      Object current = queue.poll();
      for (E edge : outEdgesMap.getOrDefault(current, Collections.emptyList())) {
        Object nextId = edgeToIdExtractor.apply(edge);
        if (Objects.equals(nextId, toId)) {
          return true;
        }
        if (nextId != null && visited.add(nextId)) {
          queue.offer(nextId);
        }
      }
    }
    return false;
  }

  public boolean hasCycle() {
    Map<Object, Integer> state = new HashMap<>(); // null:未访问, 1:访问中, 2:已完成
    Set<Object> allIds = new LinkedHashSet<>(vertexMap.keySet());
    allIds.addAll(outEdgesMap.keySet());
    for (Object id : allIds) {
      if (state.get(id) == null && dfsHasCycle(id, state)) {
        return true;
      }
    }
    return false;
  }

  private boolean dfsHasCycle(Object currentId, Map<Object, Integer> state) {
    state.put(currentId, 1);
    for (E edge : outEdgesMap.getOrDefault(currentId, Collections.emptyList())) {
      Object nextId = edgeToIdExtractor.apply(edge);
      if (nextId == null) {
        continue;
      }
      Integer nextState = state.get(nextId);
      if (Integer.valueOf(1).equals(nextState)) {
        return true;
      }
      if (nextState == null && dfsHasCycle(nextId, state)) {
        return true;
      }
    }
    state.put(currentId, 2);
    return false;
  }

  // ==================== 度与直接前置/后续 ====================

  public int getInDegree(V vertex) {
    if (vertex == null) {
      return 0;
    }
    Object id = vertexIdExtractor.apply(vertex);
    return id == null ? 0 : inEdgesMap.getOrDefault(id, Collections.emptyList()).size();
  }

  public int getOutDegree(V vertex) {
    if (vertex == null) {
      return 0;
    }
    Object id = vertexIdExtractor.apply(vertex);
    return id == null ? 0 : outEdgesMap.getOrDefault(id, Collections.emptyList()).size();
  }

  public List<E> getOutEdges(V vertex) {
    return vertex == null ? Collections.emptyList() : getOutEdgesById(vertexIdExtractor.apply(vertex));
  }

  public List<E> getOutEdgesById(Object vertexId) {
    return vertexId == null ? Collections.emptyList() : Collections.unmodifiableList(outEdgesMap.getOrDefault(vertexId, Collections.emptyList()));
  }

  public List<E> getInEdges(V vertex) {
    return vertex == null ? Collections.emptyList() : getInEdgesById(vertexIdExtractor.apply(vertex));
  }

  public List<E> getInEdgesById(Object vertexId) {
    return vertexId == null ? Collections.emptyList() : Collections.unmodifiableList(inEdgesMap.getOrDefault(vertexId, Collections.emptyList()));
  }

  /** 获取直接前置节点（1跳） */
  public List<V> getPredecessors(V vertex) {
    return vertex == null ? Collections.emptyList() : getPredecessorsById(vertexIdExtractor.apply(vertex));
  }

  public List<V> getPredecessorsById(Object vertexId) {
    List<V> result = new ArrayList<>();
    for (E edge : getInEdgesById(vertexId)) {
      V prev = getVertex(edgeFromIdExtractor.apply(edge));
      if (prev != null) {
        result.add(prev);
      }
    }
    return result;
  }

  /** 获取直接后续节点（1跳） */
  public List<V> getSuccessors(V vertex) {
    return vertex == null ? Collections.emptyList() : getSuccessorsById(vertexIdExtractor.apply(vertex));
  }

  public List<V> getSuccessorsById(Object vertexId) {
    List<V> result = new ArrayList<>();
    for (E edge : getOutEdgesById(vertexId)) {
      V next = getVertex(edgeToIdExtractor.apply(edge));
      if (next != null) {
        result.add(next);
      }
    }
    return result;
  }

  // ==================== 所有前置/所有后续（递归BFS，防环） ====================

  /** 查询指定节点的所有前置节点（全部祖先节点） */
  public List<V> getAllPredecessors(V vertex) {
    return vertex == null ? Collections.emptyList() : getAllPredecessorsById(vertexIdExtractor.apply(vertex));
  }

  /** 根据节点ID查询所有前置节点 */
  public List<V> getAllPredecessorsById(Object vertexId) {
    return collectRelatedVertices(vertexId, inEdgesMap, edgeFromIdExtractor);
  }

  /** 查询指定节点的所有后续节点（全部后代节点） */
  public List<V> getAllSuccessors(V vertex) {
    return vertex == null ? Collections.emptyList() : getAllSuccessorsById(vertexIdExtractor.apply(vertex));
  }

  /** 根据节点ID查询所有后续节点 */
  public List<V> getAllSuccessorsById(Object vertexId) {
    return collectRelatedVertices(vertexId, outEdgesMap, edgeToIdExtractor);
  }

  /** 查询指定节点的所有前置关联边 */
  public List<E> getAllPredecessorEdges(V vertex) {
    return vertex == null ? Collections.emptyList() : getAllPredecessorEdgesById(vertexIdExtractor.apply(vertex));
  }

  public List<E> getAllPredecessorEdgesById(Object vertexId) {
    return collectRelatedEdges(vertexId, inEdgesMap, edgeFromIdExtractor);
  }

  /** 查询指定节点的所有后续关联边 */
  public List<E> getAllSuccessorEdges(V vertex) {
    return vertex == null ? Collections.emptyList() : getAllSuccessorEdgesById(vertexIdExtractor.apply(vertex));
  }

  public List<E> getAllSuccessorEdgesById(Object vertexId) {
    return collectRelatedEdges(vertexId, outEdgesMap, edgeToIdExtractor);
  }

  private List<V> collectRelatedVertices(
      Object startId,
      Map<Object, List<E>> edgeMap,
      Function<E, ?> nextIdExtractor) {
    if (startId == null || (!containsVertexById(startId) && !edgeMap.containsKey(startId))) {
      return Collections.emptyList();
    }
    List<V> result = new ArrayList<>();
    Set<Object> visited = new HashSet<>();
    Queue<Object> queue = new LinkedList<>();
    visited.add(startId);
    queue.offer(startId);
    while (!queue.isEmpty()) {
      Object currentId = queue.poll();
      for (E edge : edgeMap.getOrDefault(currentId, Collections.emptyList())) {
        Object nextId = nextIdExtractor.apply(edge);
        if (nextId != null && visited.add(nextId)) {
          V nextVertex = getVertex(nextId);
          if (nextVertex != null) {
            result.add(nextVertex);
          }
          queue.offer(nextId);
        }
      }
    }
    return result;
  }

  private List<E> collectRelatedEdges(
      Object startId,
      Map<Object, List<E>> edgeMap,
      Function<E, ?> nextIdExtractor) {
    if (startId == null || (!containsVertexById(startId) && !edgeMap.containsKey(startId))) {
      return Collections.emptyList();
    }
    List<E> result = new ArrayList<>();
    Set<Object> visitedVertices = new HashSet<>();
    Queue<Object> queue = new LinkedList<>();
    visitedVertices.add(startId);
    queue.offer(startId);
    while (!queue.isEmpty()) {
      Object currentId = queue.poll();
      for (E edge : edgeMap.getOrDefault(currentId, Collections.emptyList())) {
        result.add(edge);
        Object nextId = nextIdExtractor.apply(edge);
        if (nextId != null && visitedVertices.add(nextId)) {
          queue.offer(nextId);
        }
      }
    }
    return result;
  }

  // ==================== 根/叶/拓扑排序 ====================

  public List<V> getRootVertices() {
    List<V> roots = new ArrayList<>();
    for (V v : vertices) {
      if (isRootVertex(v)) {
        roots.add(v);
      }
    }
    return roots;
  }

  public List<V> getLeafVertices() {
    List<V> leaves = new ArrayList<>();
    for (V v : vertices) {
      if (isLeafVertex(v)) {
        leaves.add(v);
      }
    }
    return leaves;
  }

  public List<V> topologicalSort() {
    Map<Object, Integer> inDegree = new LinkedHashMap<>();
    for (Object id : vertexMap.keySet()) {
      inDegree.put(id, inEdgesMap.getOrDefault(id, Collections.emptyList()).size());
    }
    Queue<Object> queue = new LinkedList<>();
    for (Map.Entry<Object, Integer> entry : inDegree.entrySet()) {
      if (entry.getValue() == 0) {
        queue.offer(entry.getKey());
      }
    }
    List<V> sorted = new ArrayList<>();
    while (!queue.isEmpty()) {
      Object current = queue.poll();
      V v = vertexMap.get(current);
      if (v != null) {
        sorted.add(v);
      }
      for (E edge : outEdgesMap.getOrDefault(current, Collections.emptyList())) {
        Object nextId = edgeToIdExtractor.apply(edge);
        if (nextId != null && inDegree.containsKey(nextId)) {
          int deg = inDegree.get(nextId) - 1;
          inDegree.put(nextId, deg);
          if (deg == 0) {
            queue.offer(nextId);
          }
        }
      }
    }
    if (sorted.size() != vertexMap.size()) {
      throw new IllegalStateException("Graph contains a cycle, topological sort is not possible.");
    }
    return sorted;
  }
}